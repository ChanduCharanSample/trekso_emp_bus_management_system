import 'package:flutter/material.dart';

/// Static demonstration card created with a [StatelessWidget].
///
/// It presents sample employee information using consistent theme styling.
class EmployeeInfoCard extends StatelessWidget {
  const EmployeeInfoCard({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color primary = theme.colorScheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: primary.withValues(alpha: 0.12),
                  child: Icon(Icons.person, size: 32, color: primary),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ravi Kumar',
                        style: theme.textTheme.titleLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Software Engineer',
                        style: theme.textTheme.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),
            _EmployeeInfoRow(
              icon: Icons.badge_outlined,
              label: 'Employee ID',
              value: 'EMP-1024',
            ),
            const SizedBox(height: 12),
            _EmployeeInfoRow(
              icon: Icons.apartment_outlined,
              label: 'Department',
              value: 'Engineering',
            ),
            const SizedBox(height: 12),
            _EmployeeInfoRow(
              icon: Icons.route_outlined,
              label: 'Bus Route',
              value: 'Route 12 - Vijayawada to Hyderabad',
            ),
            const SizedBox(height: 12),
            _EmployeeInfoRow(
              icon: Icons.event_seat_outlined,
              label: 'Assigned Seat',
              value: '12A',
            ),
          ],
        ),
      ),
    );
  }
}

class _EmployeeInfoRow extends StatelessWidget {
  const _EmployeeInfoRow({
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
        const SizedBox(width: 10),
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(width: 12),
        Expanded(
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
