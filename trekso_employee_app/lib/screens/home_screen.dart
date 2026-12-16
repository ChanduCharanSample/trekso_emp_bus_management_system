import 'package:flutter/material.dart';

import 'package:trekso_employee_app/screens/profile_screen.dart';
import 'package:trekso_employee_app/screens/widget_demo_screen.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/info_card.dart';
import 'package:trekso_employee_app/widgets/seat_selection_widget.dart';
import 'package:trekso_employee_app/widgets/section_heading.dart';
import 'package:trekso_employee_app/widgets/welcome_widget.dart';

/// Employee dashboard showing bus commute information and quick actions.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openProfile(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen()));
  }

  void _openWidgetDemo(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const WidgetDemoScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Employee Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () => _openProfile(context),
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const WelcomeWidget(),
                  const SizedBox(height: 6),
                  Text(
                    'Here is your bus commute overview for today, Ravi.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  const SectionHeading(
                    title: 'Bus Overview',
                    subtitle: 'Your assigned bus and route details',
                  ),
                  const _InfoCardGrid(
                    cards: [
                      InfoCard(
                        title: 'Bus Number',
                        value: 'AP16AB1234',
                        icon: Icons.directions_bus_outlined,
                      ),
                      InfoCard(
                        title: 'Route',
                        value: 'Vijayawada to Hyderabad',
                        icon: Icons.route_outlined,
                      ),
                      InfoCard(
                        title: 'Pickup Time',
                        value: '7:30 AM',
                        icon: Icons.schedule_outlined,
                      ),
                      InfoCard(
                        title: 'Assigned Seat',
                        value: '12A',
                        icon: Icons.event_seat_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const SectionHeading(
                    title: 'Driver & Trip Details',
                    subtitle: 'Important information about today\'s trip',
                  ),
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _DetailRow(
                            icon: Icons.person_outline,
                            label: 'Driver Name',
                            value: 'Suresh Reddy',
                          ),
                          Divider(height: 24),
                          _DetailRow(
                            icon: Icons.phone_outlined,
                            label: 'Driver Contact',
                            value: '+91 98765 43210',
                          ),
                          Divider(height: 24),
                          _DetailRow(
                            icon: Icons.place_outlined,
                            label: 'Pickup Point',
                            value: 'Benz Circle, Vijayawada',
                          ),
                          Divider(height: 24),
                          _DetailRow(
                            icon: Icons.verified_outlined,
                            label: 'Trip Status',
                            value: 'On Time',
                          ),
                        ],
                      ),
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
                    subtitle: 'Open your profile or explore the widget demo',
                  ),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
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
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoCardGrid extends StatelessWidget {
  const _InfoCardGrid({required this.cards});

  final List<InfoCard> cards;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final int columns;
        if (width >= 880) {
          columns = 4;
        } else if (width >= 340) {
          columns = 2;
        } else {
          columns = 1;
        }
        const double spacing = 12;
        final double itemWidth = (width - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((InfoCard card) => SizedBox(width: itemWidth, child: card))
              .toList(),
        );
      },
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(flex: 2, child: Text(label, style: theme.textTheme.bodySmall)),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
