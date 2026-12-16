import 'package:flutter/material.dart';

import 'package:trekso_employee_app/core/app_theme.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';

void main() {
  runApp(const TreksoEmployeeApp());
}

/// Root widget of the Trekso Employee application.
class TreksoEmployeeApp extends StatelessWidget {
  const TreksoEmployeeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trekso Employee',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const LoginScreen(),
    );
  }
}
