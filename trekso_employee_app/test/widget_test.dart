import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:trekso_employee_app/core/app_theme.dart';
import 'package:trekso_employee_app/main.dart';
import 'package:trekso_employee_app/models/user.dart';
import 'package:trekso_employee_app/screens/admin_dashboard_screen.dart';
import 'package:trekso_employee_app/screens/driver_dashboard_screen.dart';
import 'package:trekso_employee_app/screens/home_screen.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/screens/profile_screen.dart';
import 'package:trekso_employee_app/screens/registration_screen.dart';
import 'package:trekso_employee_app/screens/widget_demo_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/services/auth_storage_service.dart';
import 'package:trekso_employee_app/utils/validators.dart';
import 'package:trekso_employee_app/widgets/counter_widget.dart';
import 'package:trekso_employee_app/widgets/custom_button.dart';
import 'package:trekso_employee_app/widgets/custom_text_field.dart';
import 'package:trekso_employee_app/widgets/info_card.dart';
import 'package:trekso_employee_app/widgets/seat_selection_widget.dart';

const String _testBaseUrl = 'http://test.local/api/v1';
const Duration _testTimeout = Duration(seconds: 2);
const String _fakeToken = 'fake-sanctum-token-for-tests';
const String _testPassword = 'TestPass123';

void main() {
  group('Validators', () {
    test('requires a non-empty email', () {
      expect(Validators.email(null), 'Email is required.');
      expect(Validators.email(''), 'Email is required.');
      expect(Validators.email('   '), 'Email is required.');
    });

    test('rejects an invalid email', () {
      expect(Validators.email('not-an-email'), 'Enter a valid email address.');
      expect(
        Validators.email('missing@domain'),
        'Enter a valid email address.',
      );
      expect(
        Validators.email('spaces in@example.test'),
        'Enter a valid email address.',
      );
    });

    test('accepts a valid email', () {
      expect(Validators.email('user@example.test'), isNull);
      expect(Validators.email('  user@example.test  '), isNull);
    });

    test('requires a non-empty password', () {
      expect(Validators.password(null), 'Password is required.');
      expect(Validators.password(''), 'Password is required.');
    });

    test('rejects a password shorter than 8 characters', () {
      expect(
        Validators.password('1234567'),
        'Password must be at least 8 characters.',
      );
    });

    test('accepts a valid password of at least 8 characters', () {
      expect(Validators.password('12345678'), isNull);
      expect(Validators.password(_testPassword), isNull);
    });

    test('rejects a password mismatch and empty confirmation', () {
      expect(
        Validators.confirmPassword('', _testPassword),
        'Please confirm your password.',
      );
      expect(
        Validators.confirmPassword('Different123', _testPassword),
        'Passwords do not match.',
      );
      expect(Validators.confirmPassword(_testPassword, _testPassword), isNull);
    });

    test('validates required fields and full name', () {
      expect(Validators.required(''), 'This field is required.');
      expect(
        Validators.required('   ', fieldName: 'Email'),
        'Email is required.',
      );
      expect(Validators.fullName(''), 'Full name is required.');
      expect(
        Validators.fullName('Al'),
        'Full name must be at least 3 characters.',
      );
      expect(Validators.fullName('New Employee'), isNull);
    });
  });

  group('User role model', () {
    test('parses roles, normalizes names and applies precedence', () {
      final User user = User.fromJson(
        _userJson(roleNames: <String>['  EMPLOYEE ', 'driver', 'AdMiN']),
      );

      expect(user.roles, <String>['EMPLOYEE', 'driver', 'AdMiN']);
      expect(user.normalizedRoles, <String>{'employee', 'driver', 'admin'});
      expect(user.primaryRole, UserRole.admin);
      expect(user.displayRole, 'EMPLOYEE, driver, AdMiN');
    });

    test('handles driver and employee roles case-insensitively', () {
      final User driver = User.fromJson(
        _userJson(roleNames: <String>['dRiVeR', 'Employee']),
      );
      final User employee = User.fromJson(
        _userJson(roleNames: <String>['EMPLOYEE']),
      );

      expect(driver.primaryRole, UserRole.driver);
      expect(employee.primaryRole, UserRole.employee);
    });

    test('returns null role for missing or unknown roles', () {
      final User missing = User.fromJson(_userJson(roleNames: <String>[]));
      final User unknown = User.fromJson(
        _userJson(roleNames: <String>['Security']),
      );

      expect(missing.primaryRole, isNull);
      expect(missing.displayRole, 'No role assigned');
      expect(unknown.primaryRole, isNull);
    });

    test('rejects a malformed user payload', () {
      expect(
        () => User.fromJson(<String, dynamic>{'id': 1, 'name': 'No Email'}),
        throwsFormatException,
      );
    });
  });

  group('API and authentication service', () {
    test(
      'successful login parses response and stores only the token',
      () async {
        final _AuthHarness harness = _AuthHarness((http.Request request) async {
          return _jsonResponse(
            _success(<String, dynamic>{
              'user': _userJson(
                id: 7,
                name: 'Login Tester',
                email: 'login.tester@example.test',
                phone: '+91 90000 00001',
                status: 'active',
                roleNames: <String>['Employee'],
              ),
              'access_token': _fakeToken,
              'token_type': 'Bearer',
            }),
          );
        });

        final User user = await harness.authService.login(
          email: '  login.tester@example.test ',
          password: _testPassword,
        );

        expect(user.id, 7);
        expect(user.name, 'Login Tester');
        expect(user.email, 'login.tester@example.test');
        expect(user.phone, '+91 90000 00001');
        expect(user.status, 'active');
        expect(user.primaryRole, UserRole.employee);

        expect(harness.requests, hasLength(1));
        final http.Request request = harness.requests.single;
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/login');
        expect(_header(request, 'Accept'), 'application/json');
        expect(_header(request, 'Content-Type'), 'application/json');

        final Map<String, dynamic> body =
            jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['email'], 'login.tester@example.test');
        expect(body['password'], _testPassword);

        expect(harness.storage.token, _fakeToken);
        expect(harness.storage.token, isNot(_testPassword));
        expect(harness.storage.saveCount, 1);
      },
    );

    test(
      'invalid credentials throw a safe 401 error and store no token',
      () async {
        final _AuthHarness harness = _AuthHarness(
          (http.Request request) async => _jsonResponse(
            _error('Invalid email or password.', 401),
            status: 401,
          ),
        );

        await expectLater(
          harness.authService.login(
            email: 'wrong@example.test',
            password: _testPassword,
          ),
          throwsA(
            isA<ApiException>()
                .having((ApiException e) => e.statusCode, 'statusCode', 401)
                .having(
                  (ApiException e) => e.userMessage,
                  'userMessage',
                  'Invalid email or password.',
                ),
          ),
        );

        expect(harness.storage.token, isNull);
        expect(harness.storage.saveCount, 0);
      },
    );

    test('missing token in a successful login response is rejected', () async {
      final _AuthHarness harness = _AuthHarness(
        (http.Request request) async => _jsonResponse(
          _success(<String, dynamic>{
            'user': _userJson(),
            'token_type': 'Bearer',
          }),
        ),
      );

      await expectLater(
        harness.authService.login(
          email: 'user@example.test',
          password: _testPassword,
        ),
        throwsA(
          isA<ApiException>().having(
            (ApiException e) => e.message,
            'message',
            'Received an unexpected response from the server.',
          ),
        ),
      );

      expect(harness.storage.token, isNull);
      expect(harness.storage.saveCount, 0);
    });

    test('malformed API response throws a safe exception', () async {
      final _AuthHarness harness = _AuthHarness(
        (http.Request request) async => http.Response(
          'not valid json',
          200,
          headers: <String, String>{'content-type': 'application/json'},
        ),
      );

      await expectLater(
        harness.authService.login(
          email: 'user@example.test',
          password: _testPassword,
        ),
        throwsA(
          isA<ApiException>()
              .having((ApiException e) => e.isNetworkError, 'network', false)
              .having(
                (ApiException e) => e.userMessage,
                'userMessage',
                'Received an unexpected response from the server.',
              ),
        ),
      );

      expect(harness.storage.token, isNull);
    });

    test(
      '422 validation errors surface the first validation message',
      () async {
        final _AuthHarness harness = _AuthHarness(
          (http.Request request) async => _jsonResponse(
            _error(
              'Validation failed.',
              422,
              errors: <String, dynamic>{
                'email': <String>['The email field is required.'],
              },
            ),
            status: 422,
          ),
        );

        await expectLater(
          harness.authService.login(
            email: 'user@example.test',
            password: _testPassword,
          ),
          throwsA(
            isA<ApiException>()
                .having(
                  (ApiException e) => e.isValidationError,
                  'validation',
                  true,
                )
                .having(
                  (ApiException e) => e.userMessage,
                  'userMessage',
                  'The email field is required.',
                ),
          ),
        );

        expect(harness.storage.token, isNull);
        expect(harness.storage.saveCount, 0);
      },
    );

    test(
      'profile response is parsed directly under data with Bearer token',
      () async {
        final _FakeStorage storage = _FakeStorage(token: 'profile-token');
        final _AuthHarness harness = _AuthHarness(
          (http.Request request) async => _jsonResponse(
            _success(
              _userJson(
                id: 12,
                name: 'Profile Person',
                email: 'profile.person@example.test',
                phone: null,
                status: 'active',
                roleNames: <String>['Admin'],
              ),
            ),
          ),
          storage: storage,
        );

        final User user = await harness.authService.fetchProfile();

        expect(harness.requests, hasLength(1));
        final http.Request request = harness.requests.single;
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/profile');
        expect(_header(request, 'Authorization'), 'Bearer profile-token');

        expect(user.id, 12);
        expect(user.name, 'Profile Person');
        expect(user.email, 'profile.person@example.test');
        expect(user.phone, isNull);
        expect(user.status, 'active');
        expect(user.roles, <String>['Admin']);
        expect(user.primaryRole, UserRole.admin);
        expect(harness.authService.currentUser?.email, user.email);
      },
    );

    test(
      'unauthorized profile response clears stored token and user state',
      () async {
        final _FakeStorage storage = _FakeStorage(token: 'expired-token');
        final _AuthHarness harness = _AuthHarness(
          (http.Request request) async =>
              _jsonResponse(_error('Unauthenticated.', 401), status: 401),
          storage: storage,
        );

        await expectLater(
          harness.authService.fetchProfile(),
          throwsA(
            isA<ApiException>().having(
              (ApiException e) => e.isUnauthorized,
              'isUnauthorized',
              true,
            ),
          ),
        );

        expect(storage.token, isNull);
        expect(storage.deleteCount, 1);
        expect(harness.authService.currentUser, isNull);
      },
    );

    test(
      'restoreSession returns null without a token and makes no request',
      () async {
        final _AuthHarness harness = _AuthHarness(
          (http.Request request) async =>
              _jsonResponse(_error('Unexpected', 500)),
        );

        final User? result = await harness.authService.restoreSession();

        expect(result, isNull);
        expect(harness.requests, isEmpty);
        expect(harness.storage.readCount, 1);
      },
    );

    test(
      'restoreSession verifies a token and returns the backend user',
      () async {
        final _FakeStorage storage = _FakeStorage(token: 'valid-token');
        final _AuthHarness harness = _AuthHarness(
          (http.Request request) async => _jsonResponse(
            _success(
              _userJson(name: 'Restored Driver', roleNames: <String>['Driver']),
            ),
          ),
          storage: storage,
        );

        final User? user = await harness.authService.restoreSession();

        expect(user, isNotNull);
        expect(user!.name, 'Restored Driver');
        expect(user.primaryRole, UserRole.driver);
        expect(storage.token, 'valid-token');
        expect(
          _header(harness.requests.single, 'Authorization'),
          'Bearer valid-token',
        );
      },
    );

    test('restoreSession clears an invalid stored session', () async {
      final _FakeStorage storage = _FakeStorage(token: 'invalid-token');
      final _AuthHarness harness = _AuthHarness(
        (http.Request request) async =>
            _jsonResponse(_error('Unauthenticated.', 401), status: 401),
        storage: storage,
      );

      final User? user = await harness.authService.restoreSession();

      expect(user, isNull);
      expect(storage.token, isNull);
      expect(storage.deleteCount, greaterThanOrEqualTo(1));
    });

    test(
      'logout revokes token on server and clears the local session',
      () async {
        final _FakeStorage storage = _FakeStorage(token: 'logout-token');
        final _AuthHarness harness = _AuthHarness(
          (http.Request request) async =>
              _jsonResponse(_success(null, message: 'Logout successful.')),
          storage: storage,
        );

        final LogoutResult result = await harness.authService.logout();

        expect(result.serverRevoked, isTrue);
        expect(result.message, 'You have been logged out.');
        expect(storage.token, isNull);
        expect(storage.deleteCount, 1);

        final http.Request request = harness.requests.single;
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/logout');
        expect(_header(request, 'Authorization'), 'Bearer logout-token');
      },
    );

    test(
      'logout clears local token if server is unavailable without claiming revocation',
      () async {
        final _FakeStorage storage = _FakeStorage(token: 'logout-token');
        final _AuthHarness harness = _AuthHarness((http.Request request) async {
          throw http.ClientException('server unreachable');
        }, storage: storage);

        final LogoutResult result = await harness.authService.logout();

        expect(result.serverRevoked, isFalse);
        expect(result.message, contains('Signed out on this device'));
        expect(result.message, contains('server could not be reached'));
        expect(result.message, isNot('You have been logged out.'));
        expect(storage.token, isNull);
        expect(storage.deleteCount, 1);
      },
    );
  });

  group('Login screen and navigation', () {
    testWidgets('validates input and toggles password visibility', (
      WidgetTester tester,
    ) async {
      final _AuthHarness harness = _AuthHarness(
        (http.Request request) async => _jsonResponse(
          _success(<String, dynamic>{
            'user': _userJson(),
            'access_token': _fakeToken,
            'token_type': 'Bearer',
          }),
        ),
      );

      await tester.pumpWidget(
        _wrap(LoginScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Employee Login'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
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

      await _tapVisible(tester, find.text('Login'));
      await tester.pump();

      expect(find.text('Email is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
      expect(harness.requests, isEmpty);

      await tester.enterText(find.byType(TextFormField).at(0), 'not-an-email');
      await tester.enterText(find.byType(TextFormField).at(1), 'short');
      await _tapVisible(tester, find.text('Login'));
      await tester.pump();

      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(
        find.text('Password must be at least 8 characters.'),
        findsOneWidget,
      );
      expect(harness.requests, isEmpty);
    });

    testWidgets(
      'shows loading state, blocks duplicate login, and shows error',
      (WidgetTester tester) async {
        final Completer<http.Response> loginCompleter =
            Completer<http.Response>();
        final _AuthHarness harness = _AuthHarness(
          (http.Request request) => loginCompleter.future,
        );

        await tester.pumpWidget(
          _wrap(LoginScreen(authService: harness.authService)),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'user@example.test',
        );
        await tester.enterText(find.byType(TextFormField).at(1), _testPassword);
        await _tapVisible(tester, find.text('Login'));
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(
          tester.widget<CustomButton>(find.byType(CustomButton)).isLoading,
          isTrue,
        );
        expect(
          tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
          isNull,
        );
        expect(harness.requests, hasLength(1));

        await tester.tap(find.byType(ElevatedButton), warnIfMissed: false);
        await tester.pump();
        expect(harness.requests, hasLength(1));

        loginCompleter.complete(
          _jsonResponse(_error('Invalid email or password.', 401), status: 401),
        );
        await tester.pumpAndSettle();

        expect(find.text('Invalid email or password.'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(
          tester.widget<CustomButton>(find.byType(CustomButton)).isLoading,
          isFalse,
        );
      },
    );

    testWidgets(
      'employee login navigates to Employee dashboard with API data',
      (WidgetTester tester) async {
        final _AuthHarness harness = _AuthHarness((http.Request request) async {
          if (request.url.path.endsWith('/login')) {
            return _jsonResponse(
              _success(<String, dynamic>{
                'user': _userJson(
                  name: 'Employee Tester',
                  email: 'employee.tester@example.test',
                  roleNames: <String>['Employee'],
                ),
                'access_token': _fakeToken,
                'token_type': 'Bearer',
              }),
            );
          }
          if (request.url.path.endsWith('/employee/dashboard')) {
            return _jsonResponse(
              _success(<String, dynamic>{
                'user': _userJson(
                  name: 'Employee Tester',
                  email: 'employee.tester@example.test',
                  roleNames: <String>['Employee'],
                ),
                'employee': <String, dynamic>{
                  'id': 7,
                  'employee_code': 'EMP-001',
                  'department': 'Engineering',
                  'designation': 'Software Engineer',
                  'office_location': 'Hyderabad',
                  'joining_date': '2025-01-15',
                },
                'scheduled_trips_count': 4,
              }),
            );
          }
          return _jsonResponse(_error('Not found', 404), status: 404);
        });

        await tester.pumpWidget(
          _wrap(LoginScreen(authService: harness.authService)),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'employee.tester@example.test',
        );
        await tester.enterText(find.byType(TextFormField).at(1), _testPassword);
        await _tapVisible(tester, find.text('Login'));
        await tester.pumpAndSettle();

        expect(find.text('Employee Dashboard'), findsOneWidget);
        expect(find.text('Welcome to Trekso'), findsOneWidget);
        expect(
          find.text('Here is your employee overview, Employee Tester.'),
          findsOneWidget,
        );
        expect(find.text('Employee Overview'), findsOneWidget);
        expect(find.text('EMP-001'), findsOneWidget);
        expect(find.text('Engineering'), findsOneWidget);
        expect(find.text('Software Engineer'), findsOneWidget);
        expect(find.text('Hyderabad'), findsOneWidget);
        expect(find.text('Scheduled Trips'), findsOneWidget);
        expect(
          tester
              .widget<InfoCard>(
                find.widgetWithText(InfoCard, 'Scheduled Trips'),
              )
              .value,
          '4',
        );
        expect(find.text('Seat Selection'), findsOneWidget);
        expect(find.text('View Profile'), findsOneWidget);
        expect(find.text('Widget Demo'), findsOneWidget);
        expect(find.textContaining('Ravi'), findsNothing);

        expect(harness.storage.token, _fakeToken);
        expect(harness.requests, hasLength(2));
        final http.Request dashboardRequest = harness.requests.last;
        expect(dashboardRequest.url.path, '/api/v1/employee/dashboard');
        expect(
          _header(dashboardRequest, 'Authorization'),
          'Bearer $_fakeToken',
        );
      },
    );

    testWidgets('driver role navigates to Driver dashboard with API data', (
      WidgetTester tester,
    ) async {
      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        if (request.url.path.endsWith('/login')) {
          return _jsonResponse(
            _success(<String, dynamic>{
              'user': _userJson(
                name: 'Driver Tester',
                email: 'driver.tester@example.test',
                roleNames: <String>['Driver'],
              ),
              'access_token': _fakeToken,
              'token_type': 'Bearer',
            }),
          );
        }
        if (request.url.path.endsWith('/driver/dashboard')) {
          return _jsonResponse(
            _success(<String, dynamic>{
              'user': _userJson(name: 'Driver Tester'),
              'driver': <String, dynamic>{
                'id': 3,
                'driver_code': 'DRV-001',
                'license_number': 'DL-TEST-123456',
                'license_expiry': '2028-12-31',
                'experience_years': 5,
                'availability_status': 'Available',
              },
              'assigned_trips_count': 2,
            }),
          );
        }
        return _jsonResponse(_error('Not found', 404), status: 404);
      });

      await tester.pumpWidget(
        _wrap(LoginScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'driver.tester@example.test',
      );
      await tester.enterText(find.byType(TextFormField).at(1), _testPassword);
      await _tapVisible(tester, find.text('Login'));
      await tester.pumpAndSettle();

      expect(find.text('Driver Dashboard'), findsOneWidget);
      expect(
        find.text('Here is your driver overview, Driver Tester.'),
        findsOneWidget,
      );
      expect(find.text('DRV-001'), findsOneWidget);
      expect(find.text('Available'), findsOneWidget);
      expect(find.text('Assigned Trips'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('5 years'), findsOneWidget);
      expect(find.text('DL-TEST-123456'), findsOneWidget);
      expect(find.text('2028-12-31'), findsOneWidget);

      expect(harness.requests, hasLength(2));
      final http.Request request = harness.requests.last;
      expect(request.url.path, '/api/v1/driver/dashboard');
      expect(_header(request, 'Authorization'), 'Bearer $_fakeToken');
    });

    testWidgets('admin role navigates to Admin dashboard with counts', (
      WidgetTester tester,
    ) async {
      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        if (request.url.path.endsWith('/login')) {
          return _jsonResponse(
            _success(<String, dynamic>{
              'user': _userJson(
                name: 'Admin Tester',
                email: 'admin.tester@example.test',
                roleNames: <String>['Admin'],
              ),
              'access_token': _fakeToken,
              'token_type': 'Bearer',
            }),
          );
        }
        if (request.url.path.endsWith('/admin/dashboard')) {
          return _jsonResponse(
            _success(<String, dynamic>{
              'user': _userJson(name: 'Admin Tester'),
              'counts': <String, dynamic>{
                'employees': 11,
                'drivers': 4,
                'buses': 6,
                'trips': 9,
              },
            }),
          );
        }
        return _jsonResponse(_error('Not found', 404), status: 404);
      });

      await tester.pumpWidget(
        _wrap(LoginScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'admin.tester@example.test',
      );
      await tester.enterText(find.byType(TextFormField).at(1), _testPassword);
      await _tapVisible(tester, find.text('Login'));
      await tester.pumpAndSettle();

      expect(find.text('Admin Dashboard'), findsOneWidget);
      expect(
        find.text('Administrator overview for Admin Tester.'),
        findsOneWidget,
      );
      expect(find.text('Employees'), findsOneWidget);
      expect(find.text('Drivers'), findsOneWidget);
      expect(find.text('Buses'), findsOneWidget);
      expect(find.text('Trips'), findsOneWidget);
      expect(find.text('11'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('6'), findsOneWidget);
      expect(find.text('9'), findsOneWidget);

      expect(harness.requests, hasLength(2));
      final http.Request request = harness.requests.last;
      expect(request.url.path, '/api/v1/admin/dashboard');
      expect(_header(request, 'Authorization'), 'Bearer $_fakeToken');
    });

    testWidgets('unknown role shows access denied and never calls a dashboard', (
      WidgetTester tester,
    ) async {
      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        if (request.url.path.endsWith('/login')) {
          return _jsonResponse(
            _success(<String, dynamic>{
              'user': _userJson(
                name: 'Unknown Role',
                roleNames: <String>['Security'],
              ),
              'access_token': _fakeToken,
              'token_type': 'Bearer',
            }),
          );
        }
        return _jsonResponse(_error('Should not be called', 500), status: 500);
      });

      await tester.pumpWidget(
        _wrap(LoginScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'user@example.test',
      );
      await tester.enterText(find.byType(TextFormField).at(1), _testPassword);
      await _tapVisible(tester, find.text('Login'));
      await tester.pumpAndSettle();

      expect(find.text('Access Denied'), findsOneWidget);
      expect(find.text('Dashboard access unavailable'), findsOneWidget);
      expect(
        find.text(
          'Your account does not have a recognized role assigned. Please contact your administrator.',
        ),
        findsOneWidget,
      );
      expect(harness.requests, hasLength(1));
      expect(harness.requests.single.url.path, '/api/v1/login');
    });
  });

  group('Startup authentication guard', () {
    testWidgets('shows login when no token is stored', (
      WidgetTester tester,
    ) async {
      final _AuthHarness harness = _AuthHarness(
        (http.Request request) async =>
            _jsonResponse(_error('Unexpected request', 500), status: 500),
      );

      await tester.pumpWidget(
        TreksoEmployeeApp(authService: harness.authService),
      );
      await tester.pumpAndSettle();

      expect(find.text('Employee Login'), findsOneWidget);
      expect(find.text('Checking your session...'), findsNothing);
      expect(harness.requests, isEmpty);
    });

    testWidgets('verifies stored token, shows loading, then role dashboard', (
      WidgetTester tester,
    ) async {
      final Completer<http.Response> profileCompleter =
          Completer<http.Response>();
      final _FakeStorage storage = _FakeStorage(token: 'startup-token');
      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        if (request.url.path.endsWith('/profile')) {
          return profileCompleter.future;
        }
        if (request.url.path.endsWith('/driver/dashboard')) {
          return _jsonResponse(
            _success(<String, dynamic>{
              'user': _userJson(name: 'Driver Startup'),
              'driver': <String, dynamic>{
                'id': 3,
                'driver_code': 'DRV-START',
                'license_number': 'DL-START-1',
                'license_expiry': '2029-01-01',
                'experience_years': 3,
                'availability_status': 'Available',
              },
              'assigned_trips_count': 1,
            }),
          );
        }
        return _jsonResponse(_error('Not found', 404), status: 404);
      }, storage: storage);

      await tester.pumpWidget(
        TreksoEmployeeApp(authService: harness.authService),
      );
      expect(find.text('Checking your session...'), findsOneWidget);

      profileCompleter.complete(
        _jsonResponse(
          _success(
            _userJson(
              name: 'Driver Startup',
              email: 'driver.start@example.test',
              roleNames: <String>['Driver'],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Driver Dashboard'), findsOneWidget);
      expect(find.textContaining('Driver Startup'), findsWidgets);
      expect(find.text('DRV-START'), findsOneWidget);
      expect(storage.token, 'startup-token');
      expect(harness.requests, hasLength(2));
      expect(harness.requests.first.url.path, '/api/v1/profile');
      expect(
        _header(harness.requests.first, 'Authorization'),
        'Bearer startup-token',
      );
      expect(harness.requests.last.url.path, '/api/v1/driver/dashboard');
      expect(
        _header(harness.requests.last, 'Authorization'),
        'Bearer startup-token',
      );
    });

    testWidgets('invalid stored token is cleared and returns to login', (
      WidgetTester tester,
    ) async {
      final _FakeStorage storage = _FakeStorage(token: 'expired-token');
      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        if (request.url.path.endsWith('/profile')) {
          return _jsonResponse(_error('Unauthenticated.', 401), status: 401);
        }
        return _jsonResponse(_error('Should not be called', 500), status: 500);
      }, storage: storage);

      await tester.pumpWidget(
        TreksoEmployeeApp(authService: harness.authService),
      );
      await tester.pumpAndSettle();

      expect(find.text('Employee Login'), findsOneWidget);
      expect(storage.token, isNull);
      expect(storage.deleteCount, greaterThanOrEqualTo(1));
      expect(harness.requests, hasLength(1));
      expect(harness.requests.single.url.path, '/api/v1/profile');
    });
  });

  group('Registration form', () {
    testWidgets(
      'validates locally, warns server registration is unavailable, and sends no request',
      (WidgetTester tester) async {
        final _AuthHarness harness = _AuthHarness(
          (http.Request request) async =>
              _jsonResponse(_error('Should not be called', 500), status: 500),
        );

        await tester.pumpWidget(
          _wrap(LoginScreen(authService: harness.authService)),
        );
        await tester.pumpAndSettle();

        await _tapVisible(tester, find.text("Don't have an account? Register"));
        await tester.pumpAndSettle();

        expect(find.text('Register'), findsOneWidget);
        expect(find.text('Create an account'), findsOneWidget);
        expect(
          find.textContaining('Server-side registration is unavailable'),
          findsOneWidget,
        );
        expect(find.byType(CustomTextField), findsNWidgets(4));

        await _tapVisible(tester, find.text('Validate Registration'));
        await tester.pump();

        expect(find.text('Full name is required.'), findsOneWidget);
        expect(find.text('Email is required.'), findsOneWidget);
        expect(find.text('Password is required.'), findsOneWidget);
        expect(find.text('Please confirm your password.'), findsOneWidget);
        expect(harness.requests, isEmpty);

        await tester.enterText(find.byType(TextFormField).at(0), 'Al');
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'invalid-email',
        );
        await tester.enterText(find.byType(TextFormField).at(2), 'short');
        await tester.enterText(find.byType(TextFormField).at(3), 'different');
        await _tapVisible(tester, find.text('Validate Registration'));
        await tester.pump();

        expect(
          find.text('Full name must be at least 3 characters.'),
          findsOneWidget,
        );
        expect(find.text('Enter a valid email address.'), findsOneWidget);
        expect(
          find.text('Password must be at least 8 characters.'),
          findsOneWidget,
        );
        expect(find.text('Passwords do not match.'), findsOneWidget);
        expect(harness.requests, isEmpty);

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'New Employee',
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'new.employee@example.test',
        );
        await tester.enterText(find.byType(TextFormField).at(2), _testPassword);
        await tester.enterText(find.byType(TextFormField).at(3), _testPassword);
        await _tapVisible(tester, find.text('Validate Registration'));
        await tester.pump();

        expect(
          tester.widget<CustomButton>(find.byType(CustomButton)).isLoading,
          isTrue,
        );
        expect(
          tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
          isNull,
        );

        await tester.pumpAndSettle();

        expect(
          find.textContaining('no account was created and no request was sent'),
          findsOneWidget,
        );
        expect(harness.requests, isEmpty);

        await _tapVisible(tester, find.text('Already have an account? Login'));
        await tester.pumpAndSettle();
        expect(find.text('Employee Login'), findsOneWidget);
      },
    );
  });

  group('Profile screen', () {
    testWidgets('loads employee details and updates the phone', (
      WidgetTester tester,
    ) async {
      final Completer<http.Response> profileCompleter =
          Completer<http.Response>();
      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        if (request.method == 'PUT') {
          final Map<String, dynamic> body =
              jsonDecode(request.body) as Map<String, dynamic>;
          return _jsonResponse(
            _success(_employeeJson(phone: body['phone'] as String)),
          );
        }
        return profileCompleter.future;
      }, storage: _FakeStorage(token: 'profile-token'));

      await tester.pumpWidget(
        _wrap(
          ProfileScreen(
            user: _userFrom(name: 'Initial Name'),
            authService: harness.authService,
          ),
        ),
      );
      expect(find.text('Loading profile...'), findsOneWidget);
      profileCompleter.complete(_jsonResponse(_success(_employeeJson())));
      await tester.pumpAndSettle();
      expect(find.text('Fetched Profile'), findsOneWidget);
      expect(find.text('EMP-TEST'), findsOneWidget);
      expect(find.text('fetched@example.test'), findsOneWidget);
      expect(find.text('+91 90000 11111'), findsOneWidget);
      await _tapVisible(tester, find.text('Edit Phone'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Phone'), findsOneWidget);
      expect(find.byType(TextFormField), findsOneWidget);
      final TextFormField phoneField = tester.widget<TextFormField>(
        find.byType(TextFormField),
      );
      expect(phoneField.controller?.text, '+91 90000 11111');
      await tester.enterText(find.byType(TextFormField), '+91-9000000000');
      await _tapVisible(tester, find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(
        find.text('Employee profile updated successfully.'),
        findsOneWidget,
      );
      expect(find.text('+91-9000000000'), findsOneWidget);
      expect(find.text('EMP-TEST'), findsOneWidget);
      expect(find.text('fetched@example.test'), findsOneWidget);
      expect(harness.requests.last.method, 'PUT');
      expect(harness.requests.last.url.path, '/api/v1/employee/profile');
      expect(
        _header(harness.requests.last, 'Authorization'),
        'Bearer profile-token',
      );
      expect(jsonDecode(harness.requests.last.body), <String, dynamic>{
        'phone': '+91-9000000000',
      });
    });

    testWidgets('edit phone can be cancelled without saving', (
      WidgetTester tester,
    ) async {
      final _AuthHarness harness = _AuthHarness(
        (http.Request request) async =>
            _jsonResponse(_success(_employeeJson())),
        storage: _FakeStorage(token: 'profile-token'),
      );

      await tester.pumpWidget(
        _wrap(
          ProfileScreen(user: _userFrom(), authService: harness.authService),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('+91 90000 11111'), findsOneWidget);

      await _tapVisible(tester, find.text('Edit Phone'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '+91-9999999999');
      await _tapVisible(tester, find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Employee Profile'), findsOneWidget);
      expect(find.text('Fetched Profile'), findsOneWidget);
      expect(find.text('+91 90000 11111'), findsOneWidget);
      expect(find.text('+91-9999999999'), findsNothing);
      expect(find.text('Employee profile updated successfully.'), findsNothing);
      expect(harness.requests, hasLength(1));
      expect(harness.requests.single.method, 'GET');
    });

    testWidgets('edit phone validates input locally before sending a request', (
      WidgetTester tester,
    ) async {
      final _AuthHarness harness = _AuthHarness(
        (http.Request request) async =>
            _jsonResponse(_success(_employeeJson())),
        storage: _FakeStorage(token: 'profile-token'),
      );

      await tester.pumpWidget(
        _wrap(
          ProfileScreen(user: _userFrom(), authService: harness.authService),
        ),
      );
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text('Edit Phone'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), 'not-a-phone');
      await _tapVisible(tester, find.text('Save changes'));
      await tester.pumpAndSettle();

      expect(
        find.text('Enter a valid phone number of up to 20 characters.'),
        findsOneWidget,
      );
      expect(find.text('Edit Phone'), findsOneWidget);
      expect(harness.requests, hasLength(1));
      expect(harness.requests.single.method, 'GET');
    });

    testWidgets('edit phone displays server validation errors safely', (
      WidgetTester tester,
    ) async {
      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        if (request.method == 'PUT') {
          return _jsonResponse(
            _error(
              'Validation failed.',
              422,
              errors: <String, dynamic>{
                'phone': <String>['The phone format is invalid.'],
              },
            ),
            status: 422,
          );
        }
        return _jsonResponse(_success(_employeeJson()));
      }, storage: _FakeStorage(token: 'profile-token'));

      await tester.pumpWidget(
        _wrap(
          ProfileScreen(user: _userFrom(), authService: harness.authService),
        ),
      );
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text('Edit Phone'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '+91-9000000000');
      await _tapVisible(tester, find.text('Save changes'));
      await tester.pumpAndSettle();

      expect(find.text('The phone format is invalid.'), findsOneWidget);
      expect(find.text('Edit Phone'), findsOneWidget);
      expect(
        harness.requests.where(
          (http.Request request) => request.method == 'PUT',
        ),
        hasLength(1),
      );
    });

    testWidgets('profile load shows network error and recovers on retry', (
      WidgetTester tester,
    ) async {
      int calls = 0;
      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        calls++;
        if (calls == 1) {
          throw http.ClientException('offline');
        }
        return _jsonResponse(_success(_employeeJson()));
      }, storage: _FakeStorage(token: 'profile-token'));

      await tester.pumpWidget(
        _wrap(
          ProfileScreen(user: _userFrom(), authService: harness.authService),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Unable to connect to the server. Please check your internet connection.',
        ),
        findsOneWidget,
      );

      await _tapVisible(tester, find.text('Retry Profile'));
      await tester.pumpAndSettle();

      expect(find.text('Fetched Profile'), findsOneWidget);
      expect(calls, 2);
    });

    testWidgets('shows an error and retries employee profile loading', (
      WidgetTester tester,
    ) async {
      int calls = 0;
      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        calls++;
        return calls == 1
            ? _jsonResponse(_error('Server error', 500), status: 500)
            : _jsonResponse(_success(_employeeJson()));
      }, storage: _FakeStorage(token: 'profile-token'));
      await tester.pumpWidget(
        _wrap(
          ProfileScreen(user: _userFrom(), authService: harness.authService),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('The server encountered an error. Please try again later.'),
        findsOneWidget,
      );
      await _tapVisible(tester, find.text('Retry Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Fetched Profile'), findsOneWidget);
      expect(calls, 2);
    });

    testWidgets(
      'unauthorized profile fetch clears token and redirects to login',
      (WidgetTester tester) async {
        final _FakeStorage storage = _FakeStorage(token: 'expired-token');
        final _AuthHarness harness = _AuthHarness(
          (http.Request request) async =>
              _jsonResponse(_error('Unauthenticated.', 401), status: 401),
          storage: storage,
        );

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              user: _userFrom(name: 'Expired User'),
              authService: harness.authService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Employee Login'), findsOneWidget);
        expect(
          find.text('Your session has expired. Please log in again.'),
          findsOneWidget,
        );
        expect(storage.token, isNull);
      },
    );

    testWidgets(
      'logout revokes server token, clears storage, and prevents back navigation',
      (WidgetTester tester) async {
        final _FakeStorage storage = _FakeStorage(token: 'logout-token');
        final _AuthHarness harness = _AuthHarness((http.Request request) async {
          if (request.url.path.endsWith('/profile')) {
            return _jsonResponse(_success(_userJson(name: 'Logout User')));
          }
          if (request.url.path.endsWith('/logout')) {
            return _jsonResponse(_success(null, message: 'Logout successful.'));
          }
          return _jsonResponse(_error('Not found', 404), status: 404);
        }, storage: storage);

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              user: _userFrom(name: 'Logout User'),
              authService: harness.authService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await _tapVisible(tester, find.text('Logout'));
        await tester.pumpAndSettle();

        expect(find.text('Employee Login'), findsOneWidget);
        expect(find.text('You have been logged out.'), findsOneWidget);
        expect(find.byType(BackButton), findsNothing);
        expect(storage.token, isNull);
        expect(harness.requests, hasLength(2));
        expect(harness.requests.last.method, 'POST');
        expect(harness.requests.last.url.path, '/api/v1/logout');
        expect(
          _header(harness.requests.last, 'Authorization'),
          'Bearer logout-token',
        );
      },
    );

    testWidgets(
      'offline logout clears local token without claiming server revocation',
      (WidgetTester tester) async {
        final _FakeStorage storage = _FakeStorage(token: 'logout-token');
        final _AuthHarness harness = _AuthHarness((http.Request request) async {
          if (request.url.path.endsWith('/profile')) {
            return _jsonResponse(_success(_userJson(name: 'Offline Logout')));
          }
          if (request.url.path.endsWith('/logout')) {
            throw http.ClientException('offline');
          }
          return _jsonResponse(_error('Not found', 404), status: 404);
        }, storage: storage);

        await tester.pumpWidget(
          _wrap(
            ProfileScreen(
              user: _userFrom(name: 'Offline Logout'),
              authService: harness.authService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await _tapVisible(tester, find.text('Logout'));
        await tester.pumpAndSettle();

        expect(find.text('Employee Login'), findsOneWidget);
        expect(
          find.textContaining('Signed out on this device'),
          findsOneWidget,
        );
        expect(
          find.textContaining('server could not be reached'),
          findsOneWidget,
        );
        expect(find.text('You have been logged out.'), findsNothing);
        expect(storage.token, isNull);
      },
    );
  });

  group('Dashboard behavior and preserved navigation', () {
    testWidgets('employee dashboard opens real Profile and Widget Demo', (
      WidgetTester tester,
    ) async {
      final User employee = _userFrom(
        name: 'Navigation Tester',
        email: 'navigation.tester@example.test',
        roleNames: <String>['Employee'],
      );
      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        if (request.url.path.endsWith('/employee/dashboard')) {
          return _jsonResponse(
            _success(<String, dynamic>{
              'user': _userJson(
                name: 'Navigation Tester',
                email: 'navigation.tester@example.test',
                roleNames: <String>['Employee'],
              ),
              'employee': <String, dynamic>{
                'id': 1,
                'employee_code': 'EMP-NAV',
                'department': 'Operations',
                'designation': 'Coordinator',
                'office_location': 'Vijayawada',
                'joining_date': '2024-05-01',
              },
              'scheduled_trips_count': 3,
            }),
          );
        }
        if (request.url.path.endsWith('/employee/profile')) {
          return _jsonResponse(
            _success(<String, dynamic>{
              ..._employeeJson(),
              'name': 'Navigation Tester',
              'email': 'navigation.tester@example.test',
              'employee_code': 'EMP-NAV',
            }),
          );
        }
        return _jsonResponse(_error('Not found', 404), status: 404);
      }, storage: _FakeStorage(token: 'nav-token'));

      await tester.pumpWidget(
        _wrap(HomeScreen(user: employee, authService: harness.authService)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Employee Dashboard'), findsOneWidget);
      expect(find.text('EMP-NAV'), findsOneWidget);

      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();

      expect(find.text('Employee Profile'), findsOneWidget);
      expect(find.text('Navigation Tester'), findsOneWidget);
      expect(find.text('navigation.tester@example.test'), findsOneWidget);
      expect(find.text('Logout'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Employee Dashboard'), findsOneWidget);

      await _tapVisible(tester, find.text('Widget Demo'));
      await tester.pumpAndSettle();

      expect(find.text('Widget Demo'), findsOneWidget);
      expect(find.text('Counter Demo'), findsOneWidget);
    });

    testWidgets('dashboard 403 shows access denied and no privileged data', (
      WidgetTester tester,
    ) async {
      final _FakeStorage storage = _FakeStorage(token: 'forbidden-token');
      final _AuthHarness harness = _AuthHarness(
        (http.Request request) async =>
            _jsonResponse(_error('Forbidden.', 403), status: 403),
        storage: storage,
      );

      await tester.pumpWidget(
        _wrap(
          HomeScreen(
            user: _userFrom(roleNames: <String>['Employee']),
            authService: harness.authService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Employee Dashboard'), findsOneWidget);
      expect(
        find.text(
          'Access denied. You do not have permission to access this dashboard.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'The server rejected this request for your current account role.',
        ),
        findsOneWidget,
      );
      expect(find.text('Logout'), findsOneWidget);
      expect(find.text('Employee Overview'), findsNothing);
      expect(find.text('EMP-001'), findsNothing);
      expect(storage.token, 'forbidden-token');
    });

    testWidgets('dashboard 401 clears token and redirects to login', (
      WidgetTester tester,
    ) async {
      final _FakeStorage storage = _FakeStorage(token: 'expired-token');
      final _AuthHarness harness = _AuthHarness(
        (http.Request request) async =>
            _jsonResponse(_error('Unauthenticated.', 401), status: 401),
        storage: storage,
      );

      await tester.pumpWidget(
        _wrap(
          DriverDashboardScreen(
            user: _userFrom(roleNames: <String>['Driver']),
            authService: harness.authService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Employee Login'), findsOneWidget);
      expect(
        find.text('Your session has expired. Please log in again.'),
        findsOneWidget,
      );
      expect(storage.token, isNull);
    });

    testWidgets('dashboard shows loading and retry after server error', (
      WidgetTester tester,
    ) async {
      final Completer<http.Response> firstLoad = Completer<http.Response>();
      int calls = 0;
      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        calls += 1;
        if (calls == 1) {
          return firstLoad.future;
        }
        return _jsonResponse(
          _success(<String, dynamic>{
            'user': _userJson(name: 'Admin Retry'),
            'counts': <String, dynamic>{
              'employees': 2,
              'drivers': 3,
              'buses': 4,
              'trips': 5,
            },
          }),
        );
      }, storage: _FakeStorage(token: 'admin-token'));

      await tester.pumpWidget(
        _wrap(
          AdminDashboardScreen(
            user: _userFrom(name: 'Admin Retry', roleNames: <String>['Admin']),
            authService: harness.authService,
          ),
        ),
      );

      expect(find.text('Loading dashboard...'), findsOneWidget);

      firstLoad.complete(
        _jsonResponse(_error('Temporary failure', 500), status: 500),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('The server encountered an error. Please try again later.'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);

      await _tapVisible(tester, find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Admin Dashboard'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(calls, 2);
    });
  });

  group('Preserved Day 04-09 widgets and narrow layout', () {
    testWidgets('CounterWidget increments using setState', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const Scaffold(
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
        _wrap(
          const Scaffold(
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

    testWidgets('WidgetDemoScreen still renders reusable Day 04 widgets', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrap(const WidgetDemoScreen()));
      await tester.pump();

      expect(find.text('Widget Demo'), findsOneWidget);
      expect(find.text('Stateless Widgets'), findsOneWidget);
      expect(find.text('Welcome to Trekso'), findsOneWidget);
      expect(find.text('Ravi Kumar'), findsOneWidget);
      expect(find.text('Stateful Widgets'), findsOneWidget);
      expect(find.text('Counter Demo'), findsOneWidget);
      expect(find.text('Select Your Seat'), findsOneWidget);
    });

    testWidgets('screens render without overflow on a narrow phone viewport', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        if (request.url.path.endsWith('/profile')) {
          return _jsonResponse(
            _success(
              _userJson(
                name: 'Narrow View User',
                email: 'narrow.user@example.test',
                phone: '+91 90000 44444',
                status: 'active',
                roleNames: <String>['Employee'],
              ),
            ),
          );
        }
        if (request.url.path.endsWith('/employee/dashboard')) {
          return _jsonResponse(
            _success(<String, dynamic>{
              'user': _userJson(name: 'Narrow View User'),
              'employee': <String, dynamic>{
                'id': 1,
                'employee_code': 'EMP-NARROW',
                'department': 'Engineering',
                'designation': 'Software Engineer',
                'office_location': 'Hyderabad',
                'joining_date': '2025-01-15',
              },
              'scheduled_trips_count': 1,
            }),
          );
        }
        if (request.url.path.endsWith('/driver/dashboard')) {
          return _jsonResponse(
            _success(<String, dynamic>{
              'user': _userJson(name: 'Narrow Driver'),
              'driver': <String, dynamic>{
                'id': 2,
                'driver_code': 'DRV-NARROW',
                'license_number': 'DL-NARROW-123456',
                'license_expiry': '2029-12-31',
                'experience_years': 6,
                'availability_status': 'Available',
              },
              'assigned_trips_count': 2,
            }),
          );
        }
        if (request.url.path.endsWith('/admin/dashboard')) {
          return _jsonResponse(
            _success(<String, dynamic>{
              'user': _userJson(name: 'Narrow Admin'),
              'counts': <String, dynamic>{
                'employees': 10,
                'drivers': 2,
                'buses': 5,
                'trips': 7,
              },
            }),
          );
        }
        return _jsonResponse(_error('Not found', 404), status: 404);
      }, storage: _FakeStorage(token: 'narrow-token'));

      final List<Widget> screens = <Widget>[
        LoginScreen(authService: harness.authService),
        HomeScreen(
          user: _userFrom(name: 'Narrow View User'),
          authService: harness.authService,
        ),
        DriverDashboardScreen(
          user: _userFrom(name: 'Narrow Driver', roleNames: <String>['Driver']),
          authService: harness.authService,
        ),
        AdminDashboardScreen(
          user: _userFrom(name: 'Narrow Admin', roleNames: <String>['Admin']),
          authService: harness.authService,
        ),
        ProfileScreen(
          user: _userFrom(name: 'Narrow View User'),
          authService: harness.authService,
        ),
        RegistrationScreen(authService: harness.authService),
        const WidgetDemoScreen(),
      ];

      for (final Widget screen in screens) {
        await tester.pumpWidget(_wrap(screen));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  });
}

Widget _wrap(Widget child) {
  return MaterialApp(theme: AppTheme.lightTheme, home: child);
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

Map<String, dynamic> _userJson({
  int id = 1,
  String name = 'Test Employee',
  String email = 'test.employee@example.test',
  String? phone = '+91 90000 00000',
  String? status = 'active',
  List<String> roleNames = const <String>['Employee'],
}) {
  return <String, dynamic>{
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'status': status,
    'roles': <Map<String, dynamic>>[
      for (int index = 0; index < roleNames.length; index++)
        <String, dynamic>{'id': index + 1, 'name': roleNames[index]},
    ],
  };
}

User _userFrom({
  int id = 1,
  String name = 'Test Employee',
  String email = 'test.employee@example.test',
  String? phone = '+91 90000 00000',
  String? status = 'active',
  List<String> roleNames = const <String>['Employee'],
}) {
  return User.fromJson(
    _userJson(
      id: id,
      name: name,
      email: email,
      phone: phone,
      status: status,
      roleNames: roleNames,
    ),
  );
}

http.Response _jsonResponse(Map<String, dynamic> body, {int status = 200}) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: <String, String>{'content-type': 'application/json'},
  );
}

Map<String, dynamic> _success(
  Map<String, dynamic>? data, {
  String message = 'Success',
}) {
  return <String, dynamic>{'success': true, 'message': message, 'data': data};
}

Map<String, dynamic> _error(
  String message,
  int status, {
  Map<String, dynamic>? errors,
}) {
  return <String, dynamic>{
    'success': false,
    'message': message,
    'errors': errors,
    'data': null,
  };
}

String? _header(http.Request request, String name) {
  for (final MapEntry<String, String> entry in request.headers.entries) {
    if (entry.key.toLowerCase() == name.toLowerCase()) {
      return entry.value;
    }
  }
  return null;
}

class _FakeStorage implements AuthStorageService {
  _FakeStorage({this.token});

  String? token;
  int saveCount = 0;
  int readCount = 0;
  int deleteCount = 0;

  @override
  Future<void> saveToken(String token) async {
    saveCount += 1;
    this.token = token;
  }

  @override
  Future<String?> readToken() async {
    readCount += 1;
    return token;
  }

  @override
  Future<void> deleteToken() async {
    deleteCount += 1;
    token = null;
  }
}

class _AuthHarness {
  _AuthHarness(this.handler, {_FakeStorage? storage})
    : storage = storage ?? _FakeStorage() {
    client = MockClient((http.Request request) async {
      requests.add(request);
      return handler(request);
    });
    authService = AuthService(
      apiService: ApiService(
        client: client,
        baseUrl: _testBaseUrl,
        timeout: _testTimeout,
      ),
      storage: this.storage,
    );
  }

  final Future<http.Response> Function(http.Request request) handler;
  final _FakeStorage storage;
  final List<http.Request> requests = <http.Request>[];
  late final MockClient client;
  late final AuthService authService;
}

Map<String, dynamic> _employeeJson({String phone = '+91 90000 11111'}) =>
    <String, dynamic>{
      'id': 1,
      'employee_code': 'EMP-TEST',
      'name': 'Fetched Profile',
      'email': 'fetched@example.test',
      'phone': phone,
      'department': 'IT',
      'designation': 'Developer',
      'office_location': 'Vijayawada',
      'joining_date': '2026-12-22',
    };
