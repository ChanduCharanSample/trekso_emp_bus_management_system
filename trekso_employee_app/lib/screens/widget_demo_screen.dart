import 'package:flutter/material.dart';

import 'package:trekso_employee_app/widgets/counter_widget.dart';
import 'package:trekso_employee_app/widgets/employee_info_card.dart';
import 'package:trekso_employee_app/widgets/seat_selection_widget.dart';
import 'package:trekso_employee_app/widgets/section_heading.dart';
import 'package:trekso_employee_app/widgets/welcome_widget.dart';

/// Screen that showcases the Day-04 StatelessWidget and StatefulWidget demos.
class WidgetDemoScreen extends StatelessWidget {
  const WidgetDemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Widget Demo')),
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
                    title: 'Stateless Widgets',
                    subtitle: 'WelcomeWidget and EmployeeInfoCard examples',
                  ),
                  const WelcomeWidget(),
                  const SizedBox(height: 16),
                  const EmployeeInfoCard(),
                  const SizedBox(height: 24),
                  const SectionHeading(
                    title: 'Stateful Widgets',
                    subtitle: 'CounterWidget and SeatSelectionWidget examples',
                  ),
                  const CounterWidget(),
                  const SizedBox(height: 16),
                  const SeatSelectionWidget(),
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
