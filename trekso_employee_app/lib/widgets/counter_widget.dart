import 'package:flutter/material.dart';

import 'package:trekso_employee_app/widgets/custom_button.dart';

/// Stateful demonstration widget that increments and displays a counter.
///
/// The widget owns its mutable [_count] state and calls `setState()` whenever
/// the count changes so the UI rebuilds with the new value.
class CounterWidget extends StatefulWidget {
  const CounterWidget({super.key});

  @override
  State<CounterWidget> createState() => _CounterWidgetState();
}

class _CounterWidgetState extends State<CounterWidget> {
  int _count = 0;

  void _increaseCount() {
    setState(() {
      _count++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Counter Demo', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Center(
              child: Text(
                '$_count',
                key: const Key('counter_value'),
                style: theme.textTheme.headlineLarge?.copyWith(
                  fontSize: 48,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text('Current Count', style: theme.textTheme.bodySmall),
            ),
            const SizedBox(height: 16),
            CustomButton(text: 'Increase', onPressed: _increaseCount),
          ],
        ),
      ),
    );
  }
}
