import 'package:flutter/material.dart';

import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';

/// Shown when an authenticated account has no usable dashboard role.
class AccessDeniedScreen extends StatefulWidget {
  const AccessDeniedScreen({
    super.key,
    required this.authService,
    this.message =
        'Your account does not have a recognized role assigned. Please contact your administrator.',
  });

  final AuthService authService;
  final String message;

  @override
  State<AccessDeniedScreen> createState() => _AccessDeniedScreenState();
}

class _AccessDeniedScreenState extends State<AccessDeniedScreen> {
  bool _loggingOut = false;

  Future<void> _logout() async {
    if (_loggingOut) {
      return;
    }

    setState(() {
      _loggingOut = true;
    });

    try {
      final LogoutResult result = await widget.authService.logout();
      if (!mounted) {
        return;
      }
      _goToLogin(result.message);
    } catch (_) {
      await widget.authService.clearSession();
      if (!mounted) {
        return;
      }
      _goToLogin(
        'Signed out on this device, but the server did not confirm token revocation.',
      );
    }
  }

  void _goToLogin(String notice) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) =>
            LoginScreen(authService: widget.authService, notice: notice),
      ),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Access Denied')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Icon(
                    Icons.lock_outline,
                    size: 56,
                    color: Color(0xFFB91C1C),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Dashboard access unavailable',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  MessageBanner(
                    type: MessageBannerType.error,
                    message: widget.message,
                  ),
                  const SizedBox(height: 20),
                  CustomButton(
                    text: 'Logout',
                    isLoading: _loggingOut,
                    onPressed: _logout,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
