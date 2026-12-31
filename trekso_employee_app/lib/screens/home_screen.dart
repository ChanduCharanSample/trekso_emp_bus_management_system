import 'package:flutter/material.dart';

import 'package:trekso_employee_app/core/api_config.dart';
import 'package:trekso_employee_app/models/user.dart';
import 'package:trekso_employee_app/screens/employee_route_list_screen.dart';
import 'package:trekso_employee_app/screens/profile_screen.dart';
import 'package:trekso_employee_app/screens/widget_demo_screen.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/detail_row.dart';
import 'package:trekso_employee_app/widgets/info_card.dart';
import 'package:trekso_employee_app/widgets/info_card_grid.dart';
import 'package:trekso_employee_app/widgets/message_banner.dart';
import 'package:trekso_employee_app/widgets/role_dashboard_scaffold.dart';
import 'package:trekso_employee_app/widgets/seat_selection_widget.dart';
import 'package:trekso_employee_app/widgets/section_heading.dart';
import 'package:trekso_employee_app/widgets/welcome_widget.dart';

/// Employee dashboard showing backend employee details and preserved Day 04
/// commute widgets.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.user, required this.authService});

  final User user;
  final AuthService authService;

  @override
  Widget build(BuildContext context) {
    return RoleDashboardScaffold(
      title: 'Employee Dashboard',
      endpointPath: ApiConfig.employeeDashboardPath,
      user: user,
      authService: authService,
      contentBuilder:
          (BuildContext context, Map<String, dynamic> data, User currentUser) =>
              _EmployeeDashboardContent(
                data: data,
                user: currentUser,
                authService: authService,
              ),
    );
  }
}

class _EmployeeDashboardContent extends StatelessWidget {
  const _EmployeeDashboardContent({
    required this.data,
    required this.user,
    required this.authService,
  });

  final Map<String, dynamic> data;
  final User user;
  final AuthService authService;

  void _openProfile(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(user: user, authService: authService),
      ),
    );
  }

  void _openWidgetDemo(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const WidgetDemoScreen()));
  }

  void _openRoutes(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EmployeeRouteListScreen(authService: authService),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Map<String, dynamic>? employee = _mapOrNull(data['employee']);
    final String scheduledTrips = _intText(data['scheduled_trips_count']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const WelcomeWidget(),
        const SizedBox(height: 6),
        Text(
          'Here is your employee overview, ${user.name}.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 24),
        const SectionHeading(
          title: 'Employee Overview',
          subtitle: 'Your employee profile reported by the Trekso backend',
        ),
        if (employee == null)
          const MessageBanner(
            type: MessageBannerType.info,
            message:
                'No employee profile is linked to your account yet. Only your authenticated account details are available.',
          )
        else
          InfoCardGrid(
            cards: <InfoCard>[
              InfoCard(
                title: 'Employee Code',
                value: _textOrFallback(employee['employee_code']),
                icon: Icons.badge_outlined,
              ),
              InfoCard(
                title: 'Department',
                value: _textOrFallback(employee['department']),
                icon: Icons.apartment_outlined,
              ),
              InfoCard(
                title: 'Designation',
                value: _textOrFallback(employee['designation']),
                icon: Icons.work_outline,
              ),
              InfoCard(
                title: 'Office Location',
                value: _textOrFallback(employee['office_location']),
                icon: Icons.location_city_outlined,
              ),
            ],
          ),
        const SizedBox(height: 24),
        const SectionHeading(
          title: 'Trip Summary',
          subtitle: 'Live trip count reported by the backend',
        ),
        InfoCardGrid(
          cards: <InfoCard>[
            InfoCard(
              title: 'Scheduled Trips',
              value: scheduledTrips,
              icon: Icons.schedule_outlined,
            ),
          ],
        ),
        if (employee != null) ...<Widget>[
          const SizedBox(height: 24),
          const SectionHeading(
            title: 'Employment Details',
            subtitle: 'Additional profile information from the server',
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: <Widget>[
                  DetailRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Joining Date',
                    value: _textOrFallback(employee['joining_date']),
                  ),
                  const Divider(height: 24),
                  DetailRow(
                    icon: Icons.email_outlined,
                    label: 'Email',
                    value: user.email,
                  ),
                  const Divider(height: 24),
                  DetailRow(
                    icon: Icons.verified_user_outlined,
                    label: 'Account Status',
                    value: user.status ?? 'Not provided',
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        const SectionHeading(
          title: 'Routes',
          subtitle: 'Browse active routes and their ordered stops',
        ),
        Card(
          child: ListTile(
            key: const Key('employee_routes_card'),
            leading: const Icon(Icons.route_outlined),
            title: const Text('Available Routes'),
            subtitle: const Text(
              'View active routes, stop order and pickup or drop availability.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openRoutes(context),
          ),
        ),
        const SizedBox(height: 24),
        const SectionHeading(
          title: 'Seat Selection',
          subtitle: 'Choose or change your preferred seat',
        ),
        const SeatSelectionWidget(),
        const SizedBox(height: 24),
        const SectionHeading(
          title: 'Quick Actions',
          subtitle: 'Open your profile or explore the Day 04 widget demo',
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            CustomButton(
              text: 'View Profile',
              width: 180,
              onPressed: () => _openProfile(context),
            ),
            CustomButton(
              text: 'Widget Demo',
              width: 180,
              onPressed: () => _openWidgetDemo(context),
            ),
          ],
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
