import 'package:flutter/material.dart';

import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/employee_info_card.dart';
import 'package:trekso_employee_app/widgets/section_heading.dart';

/// Employee profile screen showing sample employee details.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _logout(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Employee Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeading(
                    title: 'Profile Summary',
                    subtitle: 'Your basic employee information',
                  ),
                  const EmployeeInfoCard(),
                  const SizedBox(height: 24),
                  const SectionHeading(
                    title: 'Contact Information',
                    subtitle: 'How to reach you for commute updates',
                  ),
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _ProfileRow(
                            icon: Icons.email_outlined,
                            label: 'Email',
                            value: 'ravi.kumar@trekso.com',
                          ),
                          Divider(height: 24),
                          _ProfileRow(
                            icon: Icons.phone_outlined,
                            label: 'Phone',
                            value: '+91 98765 43210',
                          ),
                          Divider(height: 24),
                          _ProfileRow(
                            icon: Icons.location_city_outlined,
                            label: 'Work Location',
                            value: 'Trekso Tech Park, Hyderabad',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const SectionHeading(
                    title: 'Account',
                    subtitle: 'End your current demo session',
                  ),
                  CustomButton(
                    text: 'Logout',
                    onPressed: () => _logout(context),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'This returns you to the login screen.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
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

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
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
