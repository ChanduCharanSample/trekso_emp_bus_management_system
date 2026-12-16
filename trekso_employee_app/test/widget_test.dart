import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trekso_employee_app/core/app_theme.dart';
import 'package:trekso_employee_app/main.dart';
import 'package:trekso_employee_app/screens/home_screen.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/screens/profile_screen.dart';
import 'package:trekso_employee_app/screens/widget_demo_screen.dart';
import 'package:trekso_employee_app/widgets/counter_widget.dart';
import 'package:trekso_employee_app/widgets/custom_text_field.dart';
import 'package:trekso_employee_app/widgets/seat_selection_widget.dart';

void main() {
  testWidgets('Login screen renders and toggles password visibility', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TreksoEmployeeApp());

    expect(find.text('Employee Login'), findsOneWidget);
    expect(find.text('Email or Employee ID'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    CustomTextField passwordField = tester.widget<CustomTextField>(
      find.byType(CustomTextField).last,
    );
    expect(passwordField.obscureText, isTrue);

    final Finder visibilityButton = find.byIcon(Icons.visibility_outlined);
    await tester.ensureVisible(visibilityButton);
    await tester.tap(visibilityButton);
    await tester.pump();

    passwordField = tester.widget<CustomTextField>(
      find.byType(CustomTextField).last,
    );
    expect(passwordField.obscureText, isFalse);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
  });

  testWidgets('Demo login navigates from Login to Home', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TreksoEmployeeApp());

    final Finder loginButton = find.text('Login');
    await tester.ensureVisible(loginButton);
    await tester.tap(loginButton);
    await tester.pumpAndSettle();

    expect(find.text('Employee Dashboard'), findsOneWidget);
    expect(find.text('Welcome to Trekso'), findsOneWidget);
    expect(find.text('Bus Overview'), findsOneWidget);
    expect(find.text('Bus Number'), findsOneWidget);
    expect(find.text('AP16AB1234'), findsOneWidget);
    expect(find.text('View Profile'), findsOneWidget);
  });

  testWidgets('Home navigates to Profile and Profile can logout', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const HomeScreen()),
    );

    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Employee Profile'), findsOneWidget);
    expect(find.text('Ravi Kumar'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);

    final Finder logoutButton = find.text('Logout');
    await tester.ensureVisible(logoutButton);
    await tester.tap(logoutButton);
    await tester.pumpAndSettle();

    expect(find.text('Employee Login'), findsOneWidget);
  });

  testWidgets('CounterWidget increments using setState', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: CounterWidget(),
          ),
        ),
      ),
    );

    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsNothing);

    await tester.tap(find.text('Increase'));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.text('Increase'));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('SeatSelectionWidget selects and deselects seats', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: SeatSelectionWidget(),
          ),
        ),
      ),
    );

    expect(find.text('Selected Seats: 0'), findsOneWidget);

    await tester.tap(find.byKey(const Key('seat_1')));
    await tester.pump();
    expect(find.text('Selected Seats: 1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('seat_4')));
    await tester.pump();
    expect(find.text('Selected Seats: 2'), findsOneWidget);
    expect(find.text('Your seats: 1, 4'), findsOneWidget);

    await tester.tap(find.byKey(const Key('seat_1')));
    await tester.pump();
    expect(find.text('Selected Seats: 1'), findsOneWidget);
    expect(find.text('Your seats: 4'), findsOneWidget);
  });

  testWidgets('Screens render without overflow on a narrow phone viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final List<Widget> screens = <Widget>[
      const LoginScreen(),
      const HomeScreen(),
      const ProfileScreen(),
      const WidgetDemoScreen(),
    ];

    for (final Widget screen in screens) {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: screen),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
