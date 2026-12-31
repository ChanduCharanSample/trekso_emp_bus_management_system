import 'package:flutter/material.dart';

import 'package:trekso_employee_app/models/user.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/screens/profile_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';

/// Builds role-specific dashboard content once the backend authorizes access.
typedef DashboardContentBuilder =
    Widget Function(BuildContext context, Map<String, dynamic> data, User user);

/// Shared scaffold handling loading, error, forbidden and logout states for
/// role-protected dashboards.
class RoleDashboardScaffold extends StatefulWidget {
  const RoleDashboardScaffold({
    super.key,
    required this.title,
    required this.endpointPath,
    required this.user,
    required this.authService,
    required this.contentBuilder,
  });

  final String title;
  final String endpointPath;
  final User user;
  final AuthService authService;
  final DashboardContentBuilder contentBuilder;

  @override
  State<RoleDashboardScaffold> createState() => _RoleDashboardScaffoldState();
}

class _RoleDashboardScaffoldState extends State<RoleDashboardScaffold> {
  bool _loading = true;
  bool _accessDenied = false;
  bool _loggingOut = false;
  String? _errorMessage;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    try {
      final Map<String, dynamic> data = await widget.authService.fetchDashboard(
        widget.endpointPath,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _data = data;
        _loading = false;
        _accessDenied = false;
        _errorMessage = null;
      });
    } on ApiException catch (exception) {
      if (!mounted) {
        return;
      }

      if (exception.isUnauthorized) {
        await widget.authService.clearSession();
        if (!mounted) {
          return;
        }
        _redirectToLogin('Your session has expired. Please log in again.');
        return;
      }

      setState(() {
        _loading = false;
        _accessDenied = exception.isForbidden;
        _errorMessage = exception.isForbidden ? null : exception.userMessage;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _accessDenied = false;
        _errorMessage =
            'Something went wrong while loading the dashboard. Please try again.';
      });
    }
  }

  void _retry() {
    if (_loading) {
      return;
    }
    setState(() {
      _loading = true;
      _accessDenied = false;
      _errorMessage = null;
    });
    _loadDashboard();
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ProfileScreen(user: widget.user, authService: widget.authService),
      ),
    );
  }

  Future<void> _handleLogout() async {
    if (_loggingOut) {
      return;
    }

    if (mounted) {
      setState(() {
        _loggingOut = true;
      });
    }

    try {
      final LogoutResult result = await widget.authService.logout();
      if (!mounted) {
        return;
      }
      _redirectToLogin(result.message);
    } catch (_) {
      await widget.authService.clearSession();
      if (!mounted) {
        return;
      }
      _redirectToLogin(
        'Signed out on this device, but the server did not confirm token revocation.',
      );
    }
  }

  void _redirectToLogin(String notice) {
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
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: <Widget>[
          IconButton(
            tooltip: 'Profile',
            onPressed: _loggingOut ? null : _openProfile,
            icon: const Icon(Icons.person_outline),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: _loggingOut ? null : _handleLogout,
            icon: _loggingOut
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(child: _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Loading dashboard...'),
          ],
        ),
      );
    }

    if (_accessDenied) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const MessageBanner(
                  type: MessageBannerType.error,
                  message:
                      'Access denied. You do not have permission to access this dashboard.',
                ),
                const SizedBox(height: 12),
                Text(
                  'The server rejected this request for your current account role.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 20),
                CustomButton(
                  text: 'Logout',
                  isLoading: _loggingOut,
                  onPressed: _handleLogout,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                MessageBanner(
                  type: MessageBannerType.error,
                  message: _errorMessage!,
                ),
                const SizedBox(height: 20),
                CustomButton(text: 'Retry', onPressed: _retry),
              ],
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: widget.contentBuilder(
            context,
            _data ?? const <String, dynamic>{},
            widget.user,
          ),
        ),
      ),
    );
  }
}
