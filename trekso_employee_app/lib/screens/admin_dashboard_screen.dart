import 'package:flutter/material.dart';

import 'package:trekso_employee_app/core/api_config.dart';
import 'package:trekso_employee_app/models/user.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/info_card.dart';
import 'package:trekso_employee_app/widgets/info_card_grid.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';
import 'package:trekso_employee_app/widgets/role_dashboard_scaffold.dart';
import 'package:trekso_employee_app/widgets/section_heading.dart';
import 'package:trekso_employee_app/widgets/welcome_widget.dart';

/// Administrator dashboard for authenticated users with the Admin role.
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({
    super.key,
    required this.user,
    required this.authService,
  });

  final User user;
  final AuthService authService;

  @override
  Widget build(BuildContext context) {
    return RoleDashboardScaffold(
      title: 'Admin Dashboard',
      endpointPath: ApiConfig.adminDashboardPath,
      user: user,
      authService: authService,
      contentBuilder:
          (BuildContext context, Map<String, dynamic> data, User currentUser) =>
              _AdminDashboardContent(data: data, user: currentUser),
    );
  }
}

class _AdminDashboardContent extends StatelessWidget {
  const _AdminDashboardContent({required this.data, required this.user});

  final Map<String, dynamic> data;
  final User user;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Map<String, dynamic>? counts = _mapOrNull(data['counts']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const WelcomeWidget(),
        const SizedBox(height: 6),
        Text(
          'Administrator overview for ${user.name}.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 24),
        const SectionHeading(
          title: 'System Overview',
          subtitle: 'Live totals reported by the Trekso backend',
        ),
        if (counts == null)
          const MessageBanner(
            type: MessageBannerType.warning,
            message:
                'Dashboard totals were not included in the server response.',
          )
        else
          InfoCardGrid(
            cards: <InfoCard>[
              InfoCard(
                title: 'Employees',
                value: _intText(counts['employees']),
                icon: Icons.groups_outlined,
              ),
              InfoCard(
                title: 'Drivers',
                value: _intText(counts['drivers']),
                icon: Icons.person_pin_circle_outlined,
              ),
              InfoCard(
                title: 'Buses',
                value: _intText(counts['buses']),
                icon: Icons.directions_bus_outlined,
              ),
              InfoCard(
                title: 'Trips',
                value: _intText(counts['trips']),
                icon: Icons.route_outlined,
              ),
            ],
          ),
        const SizedBox(height: 24),
        const SectionHeading(
          title: 'Access Notice',
          subtitle: 'Authorized by Laravel for the Admin role',
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'This dashboard only displays data returned by the protected admin endpoint. Additional administration tools are not part of Day 10.',
                  style: theme.textTheme.bodyMedium,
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

String _intText(dynamic value) {
  if (value is num) {
    return value.toInt().toString();
  }
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  return 'Not available';
}
