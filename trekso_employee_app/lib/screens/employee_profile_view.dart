import 'package:flutter/material.dart';

import 'package:trekso_employee_app/models/employee_profile.dart';
import 'package:trekso_employee_app/screens/edit_employee_profile_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/detail_row.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';
import 'package:trekso_employee_app/widgets/section_heading.dart';

class EmployeeProfileView extends StatefulWidget {
  const EmployeeProfileView({
    super.key,
    required this.authService,
    required this.loggingOut,
    required this.onLogout,
    required this.onSessionExpired,
  });

  final AuthService authService;
  final bool loggingOut;
  final VoidCallback onLogout;
  final Future<void> Function() onSessionExpired;

  @override
  State<EmployeeProfileView> createState() => _EmployeeProfileViewState();
}

class _EmployeeProfileViewState extends State<EmployeeProfileView> {
  EmployeeProfile? _profile;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final EmployeeProfile profile = await widget.authService
          .fetchEmployeeProfile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      if (error is ApiException && error.isUnauthorized) {
        await widget.onSessionExpired();
        return;
      }
      setState(() {
        _loading = false;
        _error = error is ApiException
            ? error.statusCode == 404
                  ? 'No employee profile is linked to this account.'
                  : error.userMessage
            : 'Unable to load your profile. Please try again.';
      });
    }
  }

  Future<void> _edit() async {
    final EmployeeProfile? profile = await Navigator.of(context)
        .push<EmployeeProfile>(
          MaterialPageRoute<EmployeeProfile>(
            builder: (_) => EditEmployeeProfileScreen(
              profile: _profile!,
              authService: widget.authService,
              onSessionExpired: widget.onSessionExpired,
            ),
          ),
        );
    if (!mounted || profile == null) return;
    setState(() => _profile = profile);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Employee profile updated successfully.')),
    );
  }

  String _display(String? value) =>
      value == null || value.trim().isEmpty ? 'Not provided' : value;

  @override
  Widget build(BuildContext context) {
    final EmployeeProfile? profile = _profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Employee Profile')),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Loading profile...'),
                  ],
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (_error != null) ...<Widget>[
                          MessageBanner(
                            type: MessageBannerType.error,
                            message: _error!,
                          ),
                          const SizedBox(height: 12),
                          CustomButton(text: 'Retry Profile', onPressed: _load),
                          const SizedBox(height: 16),
                        ],
                        if (profile != null) ...<Widget>[
                          Center(
                            child: CircleAvatar(
                              radius: 38,
                              child: Text(
                                profile.name.isEmpty
                                    ? '?'
                                    : profile.name[0].toUpperCase(),
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          SectionHeading(
                            title: profile.name,
                            subtitle: profile.employeeCode,
                          ),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: <Widget>[
                                  DetailRow(
                                    icon: Icons.email_outlined,
                                    label: 'Email',
                                    value: profile.email,
                                  ),
                                  const Divider(height: 24),
                                  DetailRow(
                                    icon: Icons.phone_outlined,
                                    label: 'Phone',
                                    value: _display(profile.phone),
                                  ),
                                  const Divider(height: 24),
                                  DetailRow(
                                    icon: Icons.apartment_outlined,
                                    label: 'Department',
                                    value: _display(profile.department),
                                  ),
                                  const Divider(height: 24),
                                  DetailRow(
                                    icon: Icons.work_outline,
                                    label: 'Designation',
                                    value: _display(profile.designation),
                                  ),
                                  const Divider(height: 24),
                                  DetailRow(
                                    icon: Icons.location_city_outlined,
                                    label: 'Office location',
                                    value: _display(profile.officeLocation),
                                  ),
                                  const Divider(height: 24),
                                  DetailRow(
                                    icon: Icons.calendar_today_outlined,
                                    label: 'Joining date',
                                    value: _display(profile.joiningDate),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          CustomButton(text: 'Edit Phone', onPressed: _edit),
                          const SizedBox(height: 12),
                        ],
                        CustomButton(
                          text: 'Logout',
                          isLoading: widget.loggingOut,
                          onPressed: widget.onLogout,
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
