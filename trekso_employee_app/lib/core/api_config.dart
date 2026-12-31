/// Central configuration for the Trekso Laravel API.
class ApiConfig {
  ApiConfig._();

  /// Base URL for API v1.
  ///
  /// `10.0.2.2` is the host machine loopback address as seen from the Android
  /// emulator. Override it for another target with:
  /// `--dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1`
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  static const String loginPath = '/login';
  static const String logoutPath = '/logout';
  static const String profilePath = '/profile';
  static const String employeeProfilePath = '/employee/profile';
  static const String employeeDashboardPath = '/employee/dashboard';
  static const String driverDashboardPath = '/driver/dashboard';
  static const String adminDashboardPath = '/admin/dashboard';
  static const String adminBusesPath = '/admin/buses';
  static const String adminDriversPath = '/admin/drivers';
  static const String employeeRoutesPath = '/employee/routes';
  static const String adminRoutesPath = '/admin/routes';

  static String adminBusPath(int id) => '$adminBusesPath/$id';
  static String adminDriverPath(int id) => '$adminDriversPath/$id';
  static String adminBusAssignDriverPath(int id) =>
      '$adminBusesPath/$id/assign-driver';
  static String adminRoutePath(int id) => '$adminRoutesPath/$id';
  static String adminRouteStatusPath(int id) => '$adminRoutesPath/$id/status';
  static String adminRouteStopsPath(int id) => '$adminRoutesPath/$id/stops';
  static String adminRouteStopPath(int routeId, int stopId) =>
      '$adminRoutesPath/$routeId/stops/$stopId';

  static const Duration requestTimeout = Duration(seconds: 15);
}
