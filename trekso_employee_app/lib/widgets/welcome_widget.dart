import 'package:flutter/material.dart';

/// Stateless demonstration widget that displays a welcome message.
///
/// This widget has no mutable state; its output depends only on the theme
/// provided by the application.
class WelcomeWidget extends StatelessWidget {
  const WelcomeWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Welcome to Trekso',
          style: theme.textTheme.headlineMedium?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Employee Bus Management System',
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }
}
