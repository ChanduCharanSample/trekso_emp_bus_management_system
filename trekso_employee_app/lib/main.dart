import 'package:flutter/material.dart';

import 'package:trekso_employee_app/core/app_theme.dart';
import 'package:trekso_employee_app/core/auth_guard.dart';
import 'package:trekso_employee_app/services/auth_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TreksoEmployeeApp());
}

/// Root widget of the Trekso Employee application.
class TreksoEmployeeApp extends StatefulWidget {
  const TreksoEmployeeApp({super.key, this.authService});

  /// Optional injected service used by widget tests; production uses the
  /// default secure-storage-backed [AuthService].
  final AuthService? authService;

  @override
  State<TreksoEmployeeApp> createState() => _TreksoEmployeeAppState();
}

class _TreksoEmployeeAppState extends State<TreksoEmployeeApp> {
  AuthService? _defaultAuthService;

  AuthService get _authService =>
      widget.authService ?? (_defaultAuthService ??= AuthService());

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trekso Employee',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: AuthGuard(authService: _authService),
    );
  }
}
