import 'package:trekso_employee_app/core/api_config.dart';
import 'package:trekso_employee_app/models/bus.dart';
import 'package:trekso_employee_app/models/bus_route.dart';
import 'package:trekso_employee_app/models/driver.dart';
import 'package:trekso_employee_app/models/employee_profile.dart';
import 'package:trekso_employee_app/models/user.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_storage_service.dart';

/// Result of an attempt to revoke the session through the backend.
class LogoutResult {
  const LogoutResult({required this.serverRevoked, required this.message});

  final bool serverRevoked;
  final String message;
}

/// Coordinates Sanctum authentication requests and the active user session.
class AuthService {
  AuthService({ApiService? apiService, AuthStorageService? storage})
    : _api = apiService ?? ApiService(),
      _storage = storage ?? SecureAuthStorageService();

  final ApiService _api;
  final AuthStorageService _storage;

  User? _currentUser;

  User? get currentUser => _currentUser;

  /// Authenticates with the existing Laravel login endpoint and stores only
  /// the returned Sanctum token in secure storage.
  Future<User> login({required String email, required String password}) async {
    final Map<String, dynamic> response = await _api.post(
      ApiConfig.loginPath,
      body: <String, dynamic>{'email': email.trim(), 'password': password},
    );

    final dynamic data = response['data'];
    if (response['success'] != true || data is! Map) {
      throw const ApiException(
        message: 'Received an unexpected response from the server.',
      );
    }

    final Map<String, dynamic> dataMap = Map<String, dynamic>.from(data);
    final dynamic token = dataMap['access_token'];
    final dynamic userData = dataMap['user'];

    if (token is! String || token.trim().isEmpty || userData is! Map) {
      throw const ApiException(
        message: 'Received an unexpected response from the server.',
      );
    }

    final User user;
    try {
      user = User.fromJson(Map<String, dynamic>.from(userData));
    } catch (_) {
      throw const ApiException(
        message: 'Received an unexpected response from the server.',
      );
    }

    try {
      await _storage.saveToken(token.trim());
    } catch (_) {
      throw const ApiException(
        message: 'Unable to save your session securely on this device.',
      );
    }

    _currentUser = user;
    return user;
  }

  /// Verifies any stored token through the backend profile endpoint.
  Future<User?> restoreSession() async {
    final String? token = await _storage.readToken();
    if (token == null || token.isEmpty) {
      _currentUser = null;
      return null;
    }

    try {
      final User user = await _fetchProfileWithToken(token);
      _currentUser = user;
      return user;
    } catch (_) {
      // A token that cannot be verified must not be trusted for access.
      await clearSession();
      return null;
    }
  }

  /// Fetches the authenticated profile using the stored Bearer token.
  Future<User> fetchProfile() async {
    final String? token = await _storage.readToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        message: 'You are not signed in. Please log in again.',
        statusCode: 401,
      );
    }

    try {
      final User user = await _fetchProfileWithToken(token);
      _currentUser = user;
      return user;
    } on ApiException catch (exception) {
      if (exception.isUnauthorized) {
        await clearSession();
      }
      rethrow;
    } catch (_) {
      throw const ApiException(
        message: 'Received an unexpected response from the server.',
      );
    }
  }

  /// Fetches data from a role-protected dashboard endpoint.
  Future<Map<String, dynamic>> fetchDashboard(String path) async {
    final String? token = await _storage.readToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        message: 'You are not signed in. Please log in again.',
        statusCode: 401,
      );
    }

    try {
      final Map<String, dynamic> response = await _api.get(path, token: token);

      final dynamic data = response['data'];
      if (response['success'] != true || data is! Map) {
        throw const ApiException(
          message: 'Received an unexpected response from the server.',
        );
      }

      return Map<String, dynamic>.from(data);
    } on ApiException catch (exception) {
      if (exception.isUnauthorized) {
        await clearSession();
      }
      rethrow;
    }
  }

  Future<EmployeeProfile> fetchEmployeeProfile() => _employeeProfile();

  Future<EmployeeProfile> updateEmployeePhone(String? phone) =>
      _employeeProfile(update: true, phone: phone);

  Future<EmployeeProfile> _employeeProfile({
    bool update = false,
    String? phone,
  }) async {
    final String? token = await _storage.readToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        message: 'You are not signed in. Please log in again.',
        statusCode: 401,
      );
    }
    final Map<String, dynamic> response = update
        ? await _api.put(
            ApiConfig.employeeProfilePath,
            token: token,
            body: <String, dynamic>{'phone': phone},
          )
        : await _api.get(ApiConfig.employeeProfilePath, token: token);
    final dynamic data = response['data'];
    if (response['success'] == true && data is Map) {
      try {
        return EmployeeProfile.fromJson(Map<String, dynamic>.from(data));
      } on FormatException {
        // Report malformed payloads through the existing API error interface.
      }
    }
    throw const ApiException(
      message: 'Received an unexpected response from the server.',
    );
  }

  /// Fetches all buses with their current driver assignment (admin only).
  Future<List<Bus>> fetchBuses() async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) => _api.get(ApiConfig.adminBusesPath, token: token),
    );
    return _parseList(response, Bus.fromJson);
  }

  /// Fetches a single bus with its current driver assignment (admin only).
  Future<Bus> fetchBus(int id) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) => _api.get(ApiConfig.adminBusPath(id), token: token),
    );
    return _parseItem(response, Bus.fromJson);
  }

  /// Creates a bus from a validated request payload (admin only).
  Future<Bus> createBus(Map<String, dynamic> payload) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) =>
          _api.post(ApiConfig.adminBusesPath, body: payload, token: token),
    );
    return _parseItem(response, Bus.fromJson);
  }

  /// Updates permitted bus fields (admin only).
  Future<Bus> updateBus(int id, Map<String, dynamic> payload) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) =>
          _api.put(ApiConfig.adminBusPath(id), body: payload, token: token),
    );
    return _parseItem(response, Bus.fromJson);
  }

  /// Updates only the status field of a bus (admin only).
  Future<Bus> updateBusStatus(int id, String status) =>
      updateBus(id, <String, dynamic>{'status': status});

  /// Permanently deletes an unreferenced bus (admin only).
  Future<void> deleteBus(int id) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) => _api.delete(ApiConfig.adminBusPath(id), token: token),
    );
    _ensureSuccess(response);
  }

  /// Assigns an available driver to an active bus, replacing any current driver.
  Future<Bus> assignDriver(int busId, int driverId) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) => _api.post(
        ApiConfig.adminBusAssignDriverPath(busId),
        body: <String, dynamic>{'driver_id': driverId},
        token: token,
      ),
    );
    return _parseItem(response, Bus.fromJson);
  }

  /// Removes the current driver assignment from a bus without touching trips.
  Future<Bus> unassignDriver(int busId) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) =>
          _api.delete(ApiConfig.adminBusAssignDriverPath(busId), token: token),
    );
    return _parseItem(response, Bus.fromJson);
  }

  /// Fetches all drivers with linked user and assigned bus details (admin only).
  Future<List<Driver>> fetchDrivers() async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) => _api.get(ApiConfig.adminDriversPath, token: token),
    );
    return _parseList(response, Driver.fromJson);
  }

  /// Fetches a single driver profile (admin only).
  Future<Driver> fetchDriver(int id) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) => _api.get(ApiConfig.adminDriverPath(id), token: token),
    );
    return _parseItem(response, Driver.fromJson);
  }

  /// Creates a driver profile, optionally with a new linked user account.
  Future<Driver> createDriver(Map<String, dynamic> payload) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) =>
          _api.post(ApiConfig.adminDriversPath, body: payload, token: token),
    );
    return _parseItem(response, Driver.fromJson);
  }

  /// Updates permitted driver profile fields (admin only).
  Future<Driver> updateDriver(int id, Map<String, dynamic> payload) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) =>
          _api.put(ApiConfig.adminDriverPath(id), body: payload, token: token),
    );
    return _parseItem(response, Driver.fromJson);
  }

  /// Updates only the availability status of a driver (admin only).
  Future<Driver> updateDriverStatus(int id, String status) =>
      updateDriver(id, <String, dynamic>{'availability_status': status});

  /// Permanently deletes an unreferenced driver profile (admin only).
  Future<void> deleteDriver(int id) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) =>
          _api.delete(ApiConfig.adminDriverPath(id), token: token),
    );
    _ensureSuccess(response);
  }

  /// Fetches all routes with ordered stops and summary counts (admin only).
  Future<List<BusRoute>> fetchRoutes() async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) => _api.get(ApiConfig.adminRoutesPath, token: token),
    );
    return _parseList(response, BusRoute.fromJson);
  }

  /// Fetches a single route with its ordered stops (admin only).
  Future<BusRoute> fetchRoute(int id) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) => _api.get(ApiConfig.adminRoutePath(id), token: token),
    );
    return _parseItem(response, BusRoute.fromJson);
  }

  /// Creates a route from a validated request payload (admin only).
  Future<BusRoute> createRoute(Map<String, dynamic> payload) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) =>
          _api.post(ApiConfig.adminRoutesPath, body: payload, token: token),
    );
    return _parseItem(response, BusRoute.fromJson);
  }

  /// Updates permitted route fields (admin only).
  Future<BusRoute> updateRoute(int id, Map<String, dynamic> payload) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) =>
          _api.put(ApiConfig.adminRoutePath(id), body: payload, token: token),
    );
    return _parseItem(response, BusRoute.fromJson);
  }

  /// Activates or deactivates a route without touching trips (admin only).
  Future<BusRoute> updateRouteStatus(int id, String status) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) => _api.patch(
        ApiConfig.adminRouteStatusPath(id),
        body: <String, dynamic>{'status': status},
        token: token,
      ),
    );
    return _parseItem(response, BusRoute.fromJson);
  }

  /// Fetches the ordered stops configured for a route (admin only).
  Future<List<RouteStop>> fetchRouteStops(int routeId) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) =>
          _api.get(ApiConfig.adminRouteStopsPath(routeId), token: token),
    );
    return _parseList(response, RouteStop.fromJson);
  }

  /// Adds an existing or new stop to a route at the next sequence (admin only).
  Future<RouteStop> addRouteStop(
    int routeId,
    Map<String, dynamic> payload,
  ) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) => _api.post(
        ApiConfig.adminRouteStopsPath(routeId),
        body: payload,
        token: token,
      ),
    );
    return _parseItem(response, RouteStop.fromJson);
  }

  /// Updates stop details, sequence or pickup/drop flags on a route (admin only).
  Future<RouteStop> updateRouteStop(
    int routeId,
    int stopId,
    Map<String, dynamic> payload,
  ) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) => _api.put(
        ApiConfig.adminRouteStopPath(routeId, stopId),
        body: payload,
        token: token,
      ),
    );
    return _parseItem(response, RouteStop.fromJson);
  }

  /// Removes a stop from a route while preserving the master stop record (admin only).
  Future<void> removeRouteStop(int routeId, int stopId) async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) => _api.delete(
        ApiConfig.adminRouteStopPath(routeId, stopId),
        token: token,
      ),
    );
    _ensureSuccess(response);
  }

  /// Fetches active routes with ordered stops for the signed-in employee.
  Future<List<BusRoute>> fetchEmployeeRoutes() async {
    final Map<String, dynamic> response = await _authorizedRequest(
      (String token) => _api.get(ApiConfig.employeeRoutesPath, token: token),
    );
    return _parseList(response, BusRoute.fromJson);
  }

  Future<Map<String, dynamic>> _authorizedRequest(
    Future<Map<String, dynamic>> Function(String token) request,
  ) async {
    final String? token = await _storage.readToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        message: 'You are not signed in. Please log in again.',
        statusCode: 401,
      );
    }

    try {
      return await request(token);
    } on ApiException catch (exception) {
      if (exception.isUnauthorized) {
        await clearSession();
      }
      rethrow;
    } catch (_) {
      throw const ApiException(
        message: 'Received an unexpected response from the server.',
      );
    }
  }

  T _parseItem<T>(
    Map<String, dynamic> response,
    T Function(Map<String, dynamic> json) parser,
  ) {
    final dynamic data = response['data'];
    if (response['success'] == true && data is Map) {
      try {
        return parser(Map<String, dynamic>.from(data));
      } on FormatException {
        // Report malformed payloads through the existing API error interface.
      }
    }
    throw const ApiException(
      message: 'Received an unexpected response from the server.',
    );
  }

  List<T> _parseList<T>(
    Map<String, dynamic> response,
    T Function(Map<String, dynamic> json) parser,
  ) {
    final dynamic data = response['data'];
    if (response['success'] == true && data is List) {
      try {
        return data
            .map((dynamic item) {
              if (item is! Map) {
                throw const FormatException('Invalid list item.');
              }
              return parser(Map<String, dynamic>.from(item));
            })
            .toList(growable: false);
      } on FormatException {
        // Report malformed payloads through the existing API error interface.
      }
    }
    throw const ApiException(
      message: 'Received an unexpected response from the server.',
    );
  }

  void _ensureSuccess(Map<String, dynamic> response) {
    if (response['success'] != true) {
      throw const ApiException(
        message: 'Received an unexpected response from the server.',
      );
    }
  }

  /// Requests server-side token revocation and always clears the local session.
  Future<LogoutResult> logout() async {
    final String? token = await _storage.readToken();
    bool serverRevoked = false;
    String message;

    if (token != null && token.isNotEmpty) {
      try {
        final Map<String, dynamic> response = await _api.post(
          ApiConfig.logoutPath,
          token: token,
        );
        serverRevoked = response['success'] == true;
        message = serverRevoked
            ? 'You have been logged out.'
            : 'Signed out on this device. The server did not confirm token revocation.';
      } on ApiException catch (exception) {
        if (exception.isNetworkError || exception.isTimeout) {
          message =
              'Signed out on this device. The server could not be reached, so the session token may still be active.';
        } else {
          message =
              'Signed out on this device, but the server did not confirm token revocation.';
        }
      } catch (_) {
        message =
            'Signed out on this device, but the server did not confirm token revocation.';
      }
    } else {
      message = 'You have been signed out.';
    }

    await clearSession();
    return LogoutResult(serverRevoked: serverRevoked, message: message);
  }

  /// Clears the locally stored token and in-memory user state.
  Future<void> clearSession() async {
    _currentUser = null;
    try {
      await _storage.deleteToken();
    } catch (_) {
      // The in-memory session is cleared even if token removal fails.
    }
  }

  Future<User> _fetchProfileWithToken(String token) async {
    final Map<String, dynamic> response = await _api.get(
      ApiConfig.profilePath,
      token: token,
    );

    final dynamic data = response['data'];
    if (response['success'] != true || data is! Map) {
      throw const ApiException(
        message: 'Received an unexpected response from the server.',
      );
    }

    final Map<String, dynamic> dataMap = Map<String, dynamic>.from(data);
    final Map<String, dynamic> userMap;

    if (dataMap['id'] != null && dataMap['email'] != null) {
      userMap = dataMap;
    } else if (dataMap['user'] is Map) {
      userMap = Map<String, dynamic>.from(dataMap['user'] as Map);
    } else {
      throw const ApiException(
        message: 'Received an unexpected response from the server.',
      );
    }

    try {
      return User.fromJson(userMap);
    } catch (_) {
      throw const ApiException(
        message: 'Received an unexpected response from the server.',
      );
    }
  }
}
