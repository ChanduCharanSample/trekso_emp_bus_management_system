import 'package:flutter/material.dart';

import 'package:trekso_employee_app/models/user.dart';
import 'package:trekso_employee_app/screens/access_denied_screen.dart';
import 'package:trekso_employee_app/screens/admin_dashboard_screen.dart';
import 'package:trekso_employee_app/screens/driver_dashboard_screen.dart';
import 'package:trekso_employee_app/screens/home_screen.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/services/auth_service.dart';

/// Startup gate that restores a verified session before showing a dashboard.
class AuthGuard extends StatefulWidget {
  const AuthGuard({super.key, required this.authService});

  final AuthService authService;

  @override
  State<AuthGuard> createState() => _AuthGuardState();
}

class _AuthGuardState extends State<AuthGuard> {
  bool _checkingSession = true;
  User? _user;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    User? user;
    try {
      user = await widget.authService.restoreSession();
    } catch (_) {
      user = null;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _user = user;
      _checkingSession = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingSession) {
      return const Scaffold(
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.directions_bus_rounded,
                  size: 56,
                  color: Color(0xFF1B4F8A),
                ),
                SizedBox(height: 16),
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Checking your session...'),
              ],
            ),
          ),
        ),
      );
    }

    final User? user = _user;
    if (user == null) {
      return LoginScreen(authService: widget.authService);
    }

    return buildDashboardForUser(user, widget.authService);
  }
}

/// Selects the dashboard based strictly on backend-provided roles.
Widget buildDashboardForUser(User user, AuthService authService) {
  switch (user.primaryRole) {
    case UserRole.employee:
      return HomeScreen(user: user, authService: authService);
    case UserRole.driver:
      return DriverDashboardScreen(user: user, authService: authService);
    case UserRole.admin:
      return AdminDashboardScreen(user: user, authService: authService);
    case null:
      return AccessDeniedScreen(authService: authService);
  }
}

/// Replaces the navigation stack with the role-appropriate dashboard.
void navigateToDashboard(
  BuildContext context,
  User user,
  AuthService authService,
) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(
      builder: (_) => buildDashboardForUser(user, authService),
    ),
    (Route<dynamic> route) => false,
  );
}
