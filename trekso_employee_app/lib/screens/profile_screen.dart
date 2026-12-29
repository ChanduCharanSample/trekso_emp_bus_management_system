import 'package:flutter/material.dart';

import 'package:trekso_employee_app/models/user.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/screens/employee_profile_view.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/detail_row.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';
import 'package:trekso_employee_app/widgets/section_heading.dart';

/// Authenticated profile screen backed by `GET /api/v1/profile`.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.user,
    required this.authService,
  });

  final User user;
  final AuthService authService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late User _user;
  bool _loading = true;
  bool _usingFallback = false;
  bool _loggingOut = false;
  String? _profileError;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    if (widget.user.primaryRole != UserRole.employee) {
      _loadProfile();
    }
  }

  Future<void> _loadProfile() async {
    if (!_loading) {
      setState(() {
        _loading = true;
        _profileError = null;
      });
    }

    try {
      final User fetchedUser = await widget.authService.fetchProfile();
      if (!mounted) {
        return;
      }
      setState(() {
        _user = fetchedUser;
        _loading = false;
        _usingFallback = false;
        _profileError = null;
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
        _usingFallback = true;
        _profileError = exception.userMessage;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _usingFallback = true;
        _profileError =
            'Unable to refresh your profile right now. Please try again.';
      });
    }
  }

  Future<void> _sessionExpired() async {
    await widget.authService.clearSession();
    if (!mounted) return;
    _redirectToLogin('Your session has expired. Please log in again.');
  }

  Future<void> _handleLogout() async {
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
    if (widget.user.primaryRole == UserRole.employee) {
      return EmployeeProfileView(
        authService: widget.authService,
        loggingOut: _loggingOut,
        onLogout: _handleLogout,
        onSessionExpired: _sessionExpired,
      );
    }
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Employee Profile')),
      body: SafeArea(child: _buildBody(context, theme)),
    );
  }

  Widget _buildBody(BuildContext context, ThemeData theme) {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Loading profile...'),
          ],
        ),
      );
    }

    final String phone = _user.phone ?? 'Not provided';
    final String status = _user.status ?? 'Not provided';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (_usingFallback && _profileError != null) ...<Widget>[
                MessageBanner(
                  type: MessageBannerType.error,
                  message: _profileError!,
                ),
                const SizedBox(height: 12),
                const MessageBanner(
                  type: MessageBannerType.warning,
                  message:
                      'Showing your last authenticated session details. This information was not freshly loaded from the server.',
                ),
                const SizedBox(height: 12),
                CustomButton(text: 'Retry Profile', onPressed: _loadProfile),
                const SizedBox(height: 24),
              ],
              const SectionHeading(
                title: 'Profile Summary',
                subtitle: 'Your authenticated account information',
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: <Widget>[
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: theme.colorScheme.primary.withValues(
                          alpha: 0.12,
                        ),
                        child: Text(
                          _initialFor(_user.name),
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              _user.name,
                              style: theme.textTheme.titleLarge,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _user.displayRole,
                              style: theme.textTheme.bodyMedium,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const SectionHeading(
                title: 'Contact Information',
                subtitle: 'How Trekso reaches you for commute updates',
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: <Widget>[
                      DetailRow(
                        icon: Icons.email_outlined,
                        label: 'Email',
                        value: _user.email,
                      ),
                      const Divider(height: 24),
                      DetailRow(
                        icon: Icons.phone_outlined,
                        label: 'Phone',
                        value: phone,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const SectionHeading(
                title: 'Account Details',
                subtitle: 'Role and account status reported by the server',
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: <Widget>[
                      DetailRow(
                        icon: Icons.badge_outlined,
                        label: 'Role',
                        value: _user.displayRole,
                      ),
                      const Divider(height: 24),
                      DetailRow(
                        icon: Icons.verified_user_outlined,
                        label: 'Status',
                        value: status,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const SectionHeading(
                title: 'Account',
                subtitle: 'End your current session securely',
              ),
              CustomButton(
                text: 'Logout',
                isLoading: _loggingOut,
                onPressed: _handleLogout,
              ),
              const SizedBox(height: 12),
              Text(
                'This returns you to the login screen and clears your local session.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  static String _initialFor(String name) {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      return '?';
    }
    return trimmed.substring(0, 1).toUpperCase();
  }
}
