import 'package:trekso_employee_app/core/api_config.dart';
import 'package:trekso_employee_app/models/user.dart';
import 'package:trekso_employee_app/models/employee_profile.dart';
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
