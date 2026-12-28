import 'package:flutter/material.dart';

import 'package:trekso_employee_app/core/api_config.dart';
import 'package:trekso_employee_app/models/user.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/detail_row.dart';
import 'package:trekso_employee_app/widgets/info_card.dart';
import 'package:trekso_employee_app/widgets/info_card_grid.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';
import 'package:trekso_employee_app/widgets/role_dashboard_scaffold.dart';
import 'package:trekso_employee_app/widgets/section_heading.dart';
import 'package:trekso_employee_app/widgets/welcome_widget.dart';

/// Driver dashboard for authenticated users with the Driver role.
class DriverDashboardScreen extends StatelessWidget {
  const DriverDashboardScreen({
    super.key,
    required this.user,
    required this.authService,
  });

  final User user;
  final AuthService authService;

  @override
  Widget build(BuildContext context) {
    return RoleDashboardScaffold(
      title: 'Driver Dashboard',
      endpointPath: ApiConfig.driverDashboardPath,
      user: user,
      authService: authService,
      contentBuilder:
          (BuildContext context, Map<String, dynamic> data, User currentUser) =>
              _DriverDashboardContent(data: data, user: currentUser),
    );
  }
}

class _DriverDashboardContent extends StatelessWidget {
  const _DriverDashboardContent({required this.data, required this.user});

  final Map<String, dynamic> data;
  final User user;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Map<String, dynamic>? driver = _mapOrNull(data['driver']);
    final String assignedTrips = _intText(data['assigned_trips_count']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const WelcomeWidget(),
        const SizedBox(height: 6),
        Text(
          'Here is your driver overview, ${user.name}.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 24),
        const SectionHeading(
          title: 'Driver Overview',
          subtitle: 'Your driver profile reported by the Trekso backend',
        ),
        if (driver == null)
          const MessageBanner(
            type: MessageBannerType.info,
            message:
                'No driver profile is linked to your account yet. Only your authenticated account details are available.',
          )
        else
          InfoCardGrid(
            cards: <InfoCard>[
              InfoCard(
                title: 'Driver Code',
                value: _textOrFallback(driver['driver_code']),
                icon: Icons.badge_outlined,
              ),
              InfoCard(
                title: 'Availability',
                value: _textOrFallback(driver['availability_status']),
                icon: Icons.event_available_outlined,
              ),
              InfoCard(
                title: 'Assigned Trips',
                value: assignedTrips,
                icon: Icons.route_outlined,
              ),
              InfoCard(
                title: 'Experience',
                value: _experienceText(driver['experience_years']),
                icon: Icons.timeline_outlined,
              ),
            ],
          ),
        if (driver == null) ...<Widget>[
          const SizedBox(height: 16),
          InfoCardGrid(
            cards: <InfoCard>[
              InfoCard(
                title: 'Assigned Trips',
                value: assignedTrips,
                icon: Icons.route_outlined,
              ),
            ],
          ),
        ],
        const SizedBox(height: 24),
        const SectionHeading(
          title: 'License Information',
          subtitle: 'Details provided by the backend for your driver record',
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: <Widget>[
                DetailRow(
                  icon: Icons.credit_card_outlined,
                  label: 'License Number',
                  value: _textOrFallback(driver?['license_number']),
                ),
                const Divider(height: 24),
                DetailRow(
                  icon: Icons.event_busy_outlined,
                  label: 'License Expiry',
                  value: _textOrFallback(driver?['license_expiry']),
                ),
                const Divider(height: 24),
                DetailRow(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: user.email,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

Map<String, dynamic>? _mapOrNull(dynamic value) {
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  return null;
}

String _textOrFallback(dynamic value) {
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  if (value is num) {
    return value.toString();
  }
  return 'Not available';
}

String _intText(dynamic value) {
  if (value is num) {
    return value.toInt().toString();
  }
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  return 'Not available';
}

String _experienceText(dynamic value) {
  if (value is num) {
    return '${value.toInt()} years';
  }
  if (value is String && value.trim().isNotEmpty) {
    return '${value.trim()} years';
  }
  return 'Not available';
}
