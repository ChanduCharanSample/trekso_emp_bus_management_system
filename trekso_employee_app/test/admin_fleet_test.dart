import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:trekso_employee_app/core/app_theme.dart';
import 'package:trekso_employee_app/models/bus.dart';
import 'package:trekso_employee_app/models/driver.dart';
import 'package:trekso_employee_app/models/user.dart';
import 'package:trekso_employee_app/screens/admin_bus_list_screen.dart';
import 'package:trekso_employee_app/screens/admin_dashboard_screen.dart';
import 'package:trekso_employee_app/screens/admin_driver_list_screen.dart';
import 'package:trekso_employee_app/screens/bus_form_screen.dart';
import 'package:trekso_employee_app/screens/driver_assignment_screen.dart';
import 'package:trekso_employee_app/screens/driver_form_screen.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/services/auth_storage_service.dart';

const String _baseUrl = 'http://test.local/api/v1';
const Duration _timeout = Duration(seconds: 2);

void main() {
  group('Fleet models', () {
    test('Bus parses admin payload with assigned driver and helpers', () {
      final Bus bus = Bus.fromJson(
        _busJson(assignedDriver: _driverSummaryJson()),
      );

      expect(bus.id, 1);
      expect(bus.busNumber, 'TS-101');
      expect(bus.busName, 'City Express');
      expect(bus.capacity, 40);
      expect(bus.busType, 'AC Seater');
      expect(bus.status, 'Active');
      expect(bus.isActive, isTrue);
      expect(bus.displayName, 'City Express');
      expect(bus.typeLabel, 'AC Seater');
      expect(bus.assignedDriver, isNotNull);
      expect(bus.assignedDriver!.driverCode, 'DRV-001');
      expect(bus.assignedDriver!.displayName, 'Arjun Kumar');
      expect(bus.assignedDriver!.user?.email, 'arjun@example.test');

      final Bus unassigned = Bus.fromJson(
        _busJson(
          id: 2,
          number: 'TS-102',
          status: 'Maintenance',
          name: null,
          type: null,
        ),
      );
      expect(unassigned.assignedDriver, isNull);
      expect(unassigned.isActive, isFalse);
      expect(unassigned.displayName, 'TS-102');
      expect(unassigned.typeLabel, 'Standard');
    });

    test('Bus rejects malformed payloads', () {
      expect(
        () => Bus.fromJson(<String, dynamic>{'id': 1, 'capacity': 40}),
        throwsFormatException,
      );
      expect(
        () => Bus.fromJson(<String, dynamic>{
          'id': 1,
          'bus_number': 'TS-1',
          'capacity': 'not-a-number',
        }),
        throwsFormatException,
      );
      expect(
        () => Bus.fromJson(<String, dynamic>{
          'id': 1,
          'bus_number': 'TS-1',
          'capacity': 40,
          'assigned_driver': 'invalid',
        }),
        throwsFormatException,
      );
    });

    test('Driver parses user and assigned bus with status helpers', () {
      final Driver driver = Driver.fromJson(
        _driverJson(assignedBus: _busSummaryJson()),
      );

      expect(driver.id, 1);
      expect(driver.userId, 11);
      expect(driver.driverCode, 'DRV-001');
      expect(driver.licenseNumber, 'DL-001');
      expect(driver.licenseExpiry, '2029-12-31');
      expect(driver.experienceYears, 6);
      expect(driver.availabilityStatus, 'Assigned');
      expect(driver.isAssigned, isTrue);
      expect(driver.isAvailable, isFalse);
      expect(driver.isInactive, isFalse);
      expect(driver.displayName, 'Arjun Kumar');
      expect(driver.assignedBus?.busNumber, 'TS-101');
      expect(driver.assignedBus?.displayName, 'City Express');
      expect(driver.user?.name, 'Arjun Kumar');

      final Driver available = Driver.fromJson(
        _driverJson(
          id: 2,
          status: 'Available',
          expiry: null,
          experience: null,
          user: null,
          assignedBus: null,
        ),
      );
      expect(available.isAvailable, isTrue);
      expect(available.licenseExpiry, isNull);
      expect(available.experienceYears, isNull);
      expect(available.assignedBus, isNull);
      expect(available.displayName, 'DRV-001');

      final Driver inactive = Driver.fromJson(
        _driverJson(id: 3, status: 'Inactive'),
      );
      expect(inactive.isInactive, isTrue);
    });

    test('Driver rejects malformed payloads', () {
      expect(
        () => Driver.fromJson(<String, dynamic>{'id': 1, 'user_id': 1}),
        throwsFormatException,
      );
      expect(
        () => Driver.fromJson(<String, dynamic>{
          'id': 1,
          'user_id': 1,
          'driver_code': 'DRV-1',
          'license_number': 'DL-1',
          'user': 'invalid',
        }),
        throwsFormatException,
      );
      expect(
        () => Driver.fromJson(<String, dynamic>{
          'id': 1,
          'user_id': 1,
          'driver_code': 'DRV-1',
          'license_number': 'DL-1',
          'assigned_bus': <String, dynamic>{'id': 1},
        }),
        throwsFormatException,
      );
    });
  });

  group('Fleet AuthService and HTTP transport', () {
    test(
      'fetchBuses and fetchDrivers use admin GET paths and Bearer token',
      () async {
        final _FleetApi api = _FleetApi.seeded();
        final _AuthHarness harness = _AuthHarness(
          api.handle,
          storage: _FakeStorage(token: 'fleet-token'),
        );

        final List<Bus> buses = await harness.authService.fetchBuses();
        final List<Driver> drivers = await harness.authService.fetchDrivers();

        expect(buses, hasLength(3));
        expect(buses.first.assignedDriver?.driverCode, 'DRV-001');
        expect(buses[1].assignedDriver, isNull);
        expect(drivers, hasLength(3));
        expect(drivers.first.user?.name, 'Arjun Kumar');
        expect(drivers.first.assignedBus?.busNumber, 'TS-101');

        expect(harness.requests, hasLength(2));
        expect(harness.requests[0].method, 'GET');
        expect(harness.requests[0].url.path, '/api/v1/admin/buses');
        expect(
          _header(harness.requests[0], 'Authorization'),
          'Bearer fleet-token',
        );
        expect(_header(harness.requests[0], 'Accept'), 'application/json');
        expect(harness.requests[1].method, 'GET');
        expect(harness.requests[1].url.path, '/api/v1/admin/drivers');
        expect(
          _header(harness.requests[1], 'Authorization'),
          'Bearer fleet-token',
        );
      },
    );

    test(
      'bus CRUD and assignment service methods send expected requests',
      () async {
        final _FleetApi api = _FleetApi.seeded();
        final _AuthHarness harness = _AuthHarness(
          api.handle,
          storage: _FakeStorage(token: 'fleet-token'),
        );

        final Bus created = await harness.authService
            .createBus(<String, dynamic>{
              'bus_number': 'TS-900',
              'bus_name': 'Night Owl',
              'capacity': 28,
              'bus_type': 'AC Sleeper',
              'status': 'Active',
            });
        expect(created.busNumber, 'TS-900');

        final Bus fetched = await harness.authService.fetchBus(created.id);
        expect(fetched.id, created.id);

        final Bus updated = await harness.authService
            .updateBus(created.id, <String, dynamic>{
              'bus_number': 'TS-900',
              'bus_name': 'Night Owl Express',
              'capacity': 30,
              'bus_type': 'AC Sleeper',
              'status': 'Active',
            });
        expect(updated.busName, 'Night Owl Express');

        final Bus assigned = await harness.authService.assignDriver(
          created.id,
          2,
        );
        expect(assigned.assignedDriver?.id, 2);

        final Bus unassigned = await harness.authService.unassignDriver(
          created.id,
        );
        expect(unassigned.assignedDriver, isNull);

        final Bus inactive = await harness.authService.updateBusStatus(
          created.id,
          'Inactive',
        );
        expect(inactive.status, 'Inactive');

        await harness.authService.deleteBus(created.id);

        final http.Request postBus = harness.requests.firstWhere(
          (http.Request r) =>
              r.method == 'POST' && r.url.path == '/api/v1/admin/buses',
        );
        final Map<String, dynamic> postBody =
            jsonDecode(postBus.body) as Map<String, dynamic>;
        expect(postBody['bus_number'], 'TS-900');
        expect(postBody['capacity'], 28);
        expect(_header(postBus, 'Content-Type'), 'application/json');
        expect(_header(postBus, 'Authorization'), 'Bearer fleet-token');

        final http.Request assign = harness.requests.firstWhere(
          (http.Request r) =>
              r.url.path.endsWith('/assign-driver') && r.method == 'POST',
        );
        expect(
          assign.url.path,
          '/api/v1/admin/buses/${created.id}/assign-driver',
        );
        expect(jsonDecode(assign.body), <String, dynamic>{'driver_id': 2});

        final http.Request unassign = harness.requests.firstWhere(
          (http.Request r) =>
              r.url.path.endsWith('/assign-driver') && r.method == 'DELETE',
        );
        expect(
          unassign.url.path,
          '/api/v1/admin/buses/${created.id}/assign-driver',
        );
        expect(_header(unassign, 'Accept'), 'application/json');

        final http.Request put = harness.requests.firstWhere(
          (http.Request r) =>
              r.method == 'PUT' &&
              r.url.path == '/api/v1/admin/buses/${created.id}',
        );
        expect(put.body, contains('Night Owl Express'));

        final http.Request delete = harness.requests.last;
        expect(delete.method, 'DELETE');
        expect(delete.url.path, '/api/v1/admin/buses/${created.id}');

        expect(harness.storage.token, 'fleet-token');
      },
    );

    test(
      'driver CRUD service methods send expected requests and payloads',
      () async {
        final _FleetApi api = _FleetApi.seeded();
        final _AuthHarness harness = _AuthHarness(
          api.handle,
          storage: _FakeStorage(token: 'fleet-token'),
        );

        final Driver created = await harness.authService
            .createDriver(<String, dynamic>{
              'name': 'New Driver',
              'email': 'new.driver@example.test',
              'password': 'Password@123',
              'phone': '9876543210',
              'status': 'Active',
              'driver_code': 'DRV-900',
              'license_number': 'DL-900',
              'license_expiry': '2030-01-01',
              'experience_years': 4,
              'availability_status': 'Available',
            });
        expect(created.driverCode, 'DRV-900');
        expect(created.user?.name, 'New Driver');

        final Driver fetched = await harness.authService.fetchDriver(
          created.id,
        );
        expect(fetched.id, created.id);

        final Driver updated = await harness.authService
            .updateDriver(created.id, <String, dynamic>{
              'driver_code': 'DRV-901',
              'license_number': 'DL-901',
              'license_expiry': '2031-02-02',
              'experience_years': 5,
              'availability_status': 'On Trip',
            });
        expect(updated.driverCode, 'DRV-901');

        final Driver status = await harness.authService.updateDriverStatus(
          created.id,
          'Inactive',
        );
        expect(status.availabilityStatus, 'Inactive');

        await harness.authService.deleteDriver(created.id);

        final http.Request post = harness.requests.firstWhere(
          (http.Request r) =>
              r.method == 'POST' && r.url.path == '/api/v1/admin/drivers',
        );
        final Map<String, dynamic> postBody =
            jsonDecode(post.body) as Map<String, dynamic>;
        expect(postBody['name'], 'New Driver');
        expect(postBody['availability_status'], 'Available');
        expect(postBody.containsKey('user_id'), isFalse);

        final http.Request put = harness.requests.firstWhere(
          (http.Request r) =>
              r.method == 'PUT' &&
              r.url.path == '/api/v1/admin/drivers/${created.id}',
        );
        final Map<String, dynamic> putBody =
            jsonDecode(put.body) as Map<String, dynamic>;
        expect(putBody['driver_code'], 'DRV-901');
        expect(putBody['experience_years'], 5);
        expect(putBody.containsKey('email'), isFalse);

        final http.Request delete = harness.requests.last;
        expect(delete.method, 'DELETE');
        expect(delete.url.path, '/api/v1/admin/drivers/${created.id}');
      },
    );

    test(
      'fleet requests clear session on 401 and surface safe errors',
      () async {
        final _FakeStorage storage = _FakeStorage(token: 'expired-token');
        final _AuthHarness harness = _AuthHarness(
          (http.Request request) async =>
              _jsonResponse(_error('Unauthenticated.', 401), status: 401),
          storage: storage,
        );

        await expectLater(
          harness.authService.fetchBuses(),
          throwsA(
            isA<ApiException>()
                .having((ApiException e) => e.statusCode, 'statusCode', 401)
                .having(
                  (ApiException e) => e.isUnauthorized,
                  'unauthorized',
                  isTrue,
                ),
          ),
        );
        expect(storage.token, isNull);

        final _FakeStorage forbiddenStorage = _FakeStorage(
          token: 'valid-token',
        );
        final _AuthHarness forbidden = _AuthHarness(
          (http.Request request) async =>
              _jsonResponse(_error('Forbidden.', 403), status: 403),
          storage: forbiddenStorage,
        );

        await expectLater(
          forbidden.authService.fetchDrivers(),
          throwsA(
            isA<ApiException>()
                .having((ApiException e) => e.statusCode, 'statusCode', 403)
                .having(
                  (ApiException e) => e.userMessage,
                  'userMessage',
                  'You do not have permission to access this resource.',
                ),
          ),
        );
        expect(forbiddenStorage.token, 'valid-token');
        expect(forbidden.requests.single.url.path, '/api/v1/admin/drivers');
      },
    );

    test(
      'fleet requests without a token fail locally without an HTTP call',
      () async {
        final _AuthHarness harness = _AuthHarness(
          (http.Request request) async =>
              _jsonResponse(_error('Unexpected request', 500), status: 500),
          storage: _FakeStorage(),
        );

        await expectLater(
          harness.authService.fetchBuses(),
          throwsA(
            isA<ApiException>().having(
              (ApiException e) => e.statusCode,
              'statusCode',
              401,
            ),
          ),
        );
        expect(harness.requests, isEmpty);
      },
    );

    test(
      'fleet service maps validation, conflict and malformed payloads safely',
      () async {
        final _FakeStorage storage = _FakeStorage(token: 'valid-token');
        final _AuthHarness validation = _AuthHarness(
          (http.Request request) async => _jsonResponse(
            _error(
              'Validation failed.',
              422,
              errors: <String, dynamic>{
                'bus_number': <String>[
                  'The bus number has already been taken.',
                ],
              },
            ),
            status: 422,
          ),
          storage: storage,
        );

        await expectLater(
          validation.authService.createBus(<String, dynamic>{
            'bus_number': 'TS-1',
          }),
          throwsA(
            isA<ApiException>()
                .having((ApiException e) => e.isValidationError, '422', isTrue)
                .having(
                  (ApiException e) => e.userMessage,
                  'userMessage',
                  'The bus number has already been taken.',
                ),
          ),
        );

        final _AuthHarness conflict = _AuthHarness(
          (http.Request request) async => _jsonResponse(
            _error('Driver is already assigned to another bus.', 409),
            status: 409,
          ),
          storage: storage,
        );

        await expectLater(
          conflict.authService.assignDriver(1, 2),
          throwsA(
            isA<ApiException>()
                .having((ApiException e) => e.statusCode, 'statusCode', 409)
                .having(
                  (ApiException e) => e.userMessage,
                  'userMessage',
                  'Driver is already assigned to another bus.',
                ),
          ),
        );

        final _AuthHarness malformed = _AuthHarness(
          (http.Request request) async =>
              _jsonResponse(<String, dynamic>{'success': true, 'data': 'oops'}),
          storage: storage,
        );

        await expectLater(
          malformed.authService.fetchBuses(),
          throwsA(
            isA<ApiException>().having(
              (ApiException e) => e.message,
              'message',
              'Received an unexpected response from the server.',
            ),
          ),
        );
      },
    );
  });

  group('Admin dashboard fleet navigation', () {
    testWidgets(
      'admin dashboard links to buses, drivers and assignment screens',
      (WidgetTester tester) async {
        final _FleetApi api = _FleetApi.seeded();
        final _AuthHarness harness = _AuthHarness((http.Request request) async {
          if (request.url.path.endsWith('/admin/dashboard')) {
            return _jsonResponse(
              _success(<String, dynamic>{
                'user': _userJson(
                  name: 'Fleet Admin',
                  roleNames: <String>['Admin'],
                ),
                'counts': <String, dynamic>{
                  'employees': 1,
                  'drivers': 3,
                  'buses': 3,
                  'trips': 2,
                },
              }),
            );
          }
          return api.handle(request);
        }, storage: _FakeStorage(token: 'fleet-token'));

        await tester.pumpWidget(
          _wrap(
            AdminDashboardScreen(
              user: _adminUser(),
              authService: harness.authService,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Fleet Management'), findsOneWidget);
        expect(find.text('Bus Management'), findsOneWidget);
        expect(find.text('Driver Management'), findsOneWidget);
        expect(find.text('Driver Assignment'), findsOneWidget);

        await _tapVisible(tester, find.byKey(const Key('admin_buses_tile')));
        await tester.pumpAndSettle();
        expect(find.text('Fleet Buses'), findsOneWidget);
        expect(find.text('TS-101'), findsOneWidget);

        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        await _tapVisible(tester, find.byKey(const Key('admin_drivers_tile')));
        await tester.pumpAndSettle();
        expect(find.text('Fleet Drivers'), findsOneWidget);
        expect(find.text('DRV-001'), findsOneWidget);

        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        await _tapVisible(
          tester,
          find.byKey(const Key('admin_assignment_tile')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Available Drivers'), findsOneWidget);
        expect(find.text('Meera Nair'), findsOneWidget);
      },
    );
  });

  group('Bus management screens', () {
    testWidgets('bus list shows loading, data and empty states', (
      WidgetTester tester,
    ) async {
      final _FleetApi api = _FleetApi.seeded();
      final Completer<http.Response> firstResponse = Completer<http.Response>();
      bool first = true;
      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        if (first) {
          first = false;
          return firstResponse.future;
        }
        return api.handle(request);
      }, storage: _FakeStorage(token: 'fleet-token'));

      await tester.pumpWidget(
        _wrap(AdminBusListScreen(authService: harness.authService)),
      );
      expect(find.text('Loading buses...'), findsOneWidget);

      firstResponse.complete(_jsonResponse(_success(api.busList())));
      await tester.pumpAndSettle();

      expect(find.text('Fleet Buses'), findsOneWidget);
      expect(find.text('TS-101'), findsOneWidget);
      expect(find.text('Arjun Kumar (DRV-001)'), findsOneWidget);
      expect(find.text('TS-102'), findsOneWidget);
      expect(find.text('Not assigned'), findsNWidgets(2));

      final _FleetApi emptyApi = _FleetApi(buses: <Map<String, dynamic>>[]);
      final _AuthHarness emptyHarness = _AuthHarness(
        emptyApi.handle,
        storage: _FakeStorage(token: 'fleet-token'),
      );
      await tester.pumpWidget(
        _wrap(
          AdminBusListScreen(
            key: const ValueKey<String>('empty-bus-list'),
            authService: emptyHarness.authService,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'No buses found. Add your first bus to start building the fleet.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('bus list handles server error with retry and 403 safely', (
      WidgetTester tester,
    ) async {
      final _FleetApi api = _FleetApi.seeded();
      int calls = 0;
      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        calls += 1;
        if (calls == 1) {
          return _jsonResponse(_error('Server exploded', 500), status: 500);
        }
        return api.handle(request);
      }, storage: _FakeStorage(token: 'fleet-token'));

      await tester.pumpWidget(
        _wrap(AdminBusListScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('The server encountered an error. Please try again later.'),
        findsOneWidget,
      );
      expect(find.text('TS-101'), findsNothing);

      await _tapVisible(tester, find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('TS-101'), findsOneWidget);
      expect(calls, 2);

      final _AuthHarness forbidden = _AuthHarness(
        (http.Request request) async =>
            _jsonResponse(_error('Forbidden.', 403), status: 403),
        storage: _FakeStorage(token: 'employee-token'),
      );
      await tester.pumpWidget(
        _wrap(
          AdminBusListScreen(
            key: const ValueKey<String>('forbidden-bus-list'),
            authService: forbidden.authService,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('You do not have permission to access this resource.'),
        findsOneWidget,
      );
      expect(find.text('TS-101'), findsNothing);
    });

    testWidgets('bus list 401 clears token and redirects to login', (
      WidgetTester tester,
    ) async {
      final _FakeStorage storage = _FakeStorage(token: 'expired-token');
      final _AuthHarness harness = _AuthHarness(
        (http.Request request) async =>
            _jsonResponse(_error('Unauthenticated.', 401), status: 401),
        storage: storage,
      );

      await tester.pumpWidget(
        _wrap(AdminBusListScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(
        find.text('Your session has expired. Please log in again.'),
        findsOneWidget,
      );
      expect(storage.token, isNull);
    });

    testWidgets('bus form validates input and creates a bus through the API', (
      WidgetTester tester,
    ) async {
      final _FleetApi api = _FleetApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'fleet-token'),
      );

      await tester.pumpWidget(
        _wrap(AdminBusListScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();

      await _tapVisible(tester, find.byKey(const Key('add_bus_button')));
      await tester.pumpAndSettle();
      expect(find.text('Register New Bus'), findsOneWidget);

      await _tapVisible(tester, find.byKey(const Key('save_bus_button')));
      await tester.pumpAndSettle();
      expect(find.text('Bus number is required.'), findsOneWidget);
      expect(find.text('Capacity is required.'), findsOneWidget);
      expect(
        harness.requests.where((http.Request r) => r.method == 'POST'),
        isEmpty,
      );

      await tester.enterText(
        find.byKey(const Key('bus_number_field')),
        'TS-900',
      );
      await tester.enterText(
        find.byKey(const Key('bus_name_field')),
        'Night Owl',
      );
      await tester.enterText(find.byKey(const Key('bus_capacity_field')), '0');
      await tester.enterText(
        find.byKey(const Key('bus_type_field')),
        'AC Sleeper',
      );
      await _tapVisible(tester, find.byKey(const Key('save_bus_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('Capacity must be a whole number of at least 1.'),
        findsOneWidget,
      );
      expect(
        harness.requests.where((http.Request r) => r.method == 'POST'),
        isEmpty,
      );

      await tester.enterText(find.byKey(const Key('bus_capacity_field')), '28');
      await _tapVisible(tester, find.byKey(const Key('bus_status_dropdown')));
      await tester.pumpAndSettle();
      await _tapMenuOption(tester, 'Maintenance');

      await _tapVisible(tester, find.byKey(const Key('save_bus_button')));
      await tester.pumpAndSettle();

      expect(find.text('Fleet Buses'), findsOneWidget);
      expect(find.text('TS-900'), findsOneWidget);
      expect(find.text('Bus TS-900 created successfully.'), findsOneWidget);

      final http.Request post = harness.requests.firstWhere(
        (http.Request r) => r.method == 'POST',
      );
      expect(post.url.path, '/api/v1/admin/buses');
      expect(jsonDecode(post.body), <String, dynamic>{
        'bus_number': 'TS-900',
        'bus_name': 'Night Owl',
        'capacity': 28,
        'bus_type': 'AC Sleeper',
        'status': 'Maintenance',
      });
      expect(_header(post, 'Authorization'), 'Bearer fleet-token');
    });

    testWidgets('bus form edits an existing bus and surfaces API errors', (
      WidgetTester tester,
    ) async {
      final _FleetApi api = _FleetApi.seeded();
      bool failUpdate = true;
      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        if (request.method == 'PUT' && failUpdate) {
          return _jsonResponse(
            _error(
              'Validation failed.',
              422,
              errors: <String, dynamic>{
                'bus_number': <String>[
                  'The bus number has already been taken.',
                ],
              },
            ),
            status: 422,
          );
        }
        return api.handle(request);
      }, storage: _FakeStorage(token: 'fleet-token'));

      await tester.pumpWidget(
        _wrap(AdminBusListScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();

      await _tapVisible(tester, find.byKey(const Key('edit_bus_2')));
      await tester.pumpAndSettle();
      expect(find.text('Update Bus Details'), findsOneWidget);
      expect(find.text('TS-102'), findsOneWidget);
      expect(find.text('Hill Runner'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('bus_name_field')),
        'Hill Runner Updated',
      );
      await tester.enterText(find.byKey(const Key('bus_capacity_field')), '32');
      await _tapVisible(tester, find.byKey(const Key('save_bus_button')));
      await tester.pumpAndSettle();

      expect(
        find.text('The bus number has already been taken.'),
        findsOneWidget,
      );
      expect(find.text('Update Bus Details'), findsOneWidget);

      failUpdate = false;
      await _tapVisible(tester, find.byKey(const Key('bus_status_dropdown')));
      await _tapMenuOption(tester, 'Active');
      await _tapVisible(tester, find.byKey(const Key('save_bus_button')));
      await tester.pumpAndSettle();

      expect(find.text('Fleet Buses'), findsOneWidget);
      expect(find.text('Hill Runner Updated'), findsOneWidget);
      expect(find.text('Bus TS-102 updated successfully.'), findsOneWidget);

      final http.Request put = harness.requests.lastWhere(
        (http.Request r) => r.method == 'PUT',
      );
      expect(put.url.path, '/api/v1/admin/buses/2');
      expect(jsonDecode(put.body), <String, dynamic>{
        'bus_number': 'TS-102',
        'bus_name': 'Hill Runner Updated',
        'capacity': 32,
        'bus_type': 'Non-AC Seater',
        'status': 'Active',
      });
    });

    testWidgets(
      'bus list deactivates, reactivates and deletes with confirmations',
      (WidgetTester tester) async {
        final _FleetApi api = _FleetApi.seeded();
        final _AuthHarness harness = _AuthHarness(
          api.handle,
          storage: _FakeStorage(token: 'fleet-token'),
        );

        await tester.pumpWidget(
          _wrap(AdminBusListScreen(authService: harness.authService)),
        );
        await tester.pumpAndSettle();

        await _tapVisible(tester, find.byKey(const Key('toggle_bus_1')));
        await tester.pumpAndSettle();
        expect(find.text('Deactivate bus?'), findsOneWidget);
        await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
        await tester.pumpAndSettle();
        expect(
          harness.requests.where((http.Request r) => r.method == 'PUT'),
          isEmpty,
        );

        await _tapVisible(tester, find.byKey(const Key('toggle_bus_1')));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Deactivate'));
        await tester.pumpAndSettle();
        expect(find.text('Bus TS-101 was marked Inactive.'), findsOneWidget);
        expect(find.text('Not assigned'), findsNWidgets(3));

        final http.Request deactivate = harness.requests.firstWhere(
          (http.Request r) => r.method == 'PUT',
        );
        expect(deactivate.url.path, '/api/v1/admin/buses/1');
        expect(jsonDecode(deactivate.body), <String, dynamic>{
          'status': 'Inactive',
        });
        expect(api.assignments, isEmpty);
        expect(api.drivers.first['availability_status'], 'Available');

        await _tapVisible(tester, find.byKey(const Key('toggle_bus_1')));
        await tester.pumpAndSettle();
        expect(find.text('Bus TS-101 was marked Active.'), findsOneWidget);
        expect(
          harness.requests.where((http.Request r) => r.method == 'PUT'),
          hasLength(2),
        );

        // A bus with associated trips is rejected with a conflict message.
        api.busesWithTrips.add(3);
        await _tapVisible(tester, find.byKey(const Key('delete_bus_3')));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Bus cannot be deleted because it has associated trips. Deactivate the bus instead.',
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('bus_card_3')),
          findsOneWidget,
        );

        api.busesWithTrips.remove(3);
        await _tapVisible(tester, find.byKey(const Key('delete_bus_3')));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
        await tester.pumpAndSettle();
        expect(find.text('Bus TS-103 deleted successfully.'), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('bus_card_3')), findsNothing);
        expect(
          harness.requests.where((http.Request r) => r.method == 'DELETE'),
          hasLength(2),
        );
        expect(
          harness.requests
              .where((http.Request r) => r.method == 'DELETE')
              .map((http.Request r) => r.url.path),
          everyElement('/api/v1/admin/buses/3'),
        );
      },
    );
  });

  group('Driver management screens', () {
    testWidgets('driver list shows driver profile, user and assignment data', (
      WidgetTester tester,
    ) async {
      final _FleetApi api = _FleetApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'fleet-token'),
      );

      await tester.pumpWidget(
        _wrap(AdminDriverListScreen(authService: harness.authService)),
      );
      expect(find.text('Loading drivers...'), findsOneWidget);
      await tester.pumpAndSettle();

      expect(find.text('Fleet Drivers'), findsOneWidget);
      expect(find.text('DRV-001'), findsOneWidget);
      expect(find.text('Arjun Kumar'), findsOneWidget);
      expect(find.text('arjun@example.test'), findsOneWidget);
      expect(find.text('DL-001'), findsOneWidget);
      expect(find.text('2029-12-31'), findsOneWidget);
      expect(find.text('6 years'), findsOneWidget);
      expect(find.text('TS-101 - City Express'), findsOneWidget);
      expect(find.text('Assigned'), findsOneWidget);
      expect(find.text('Available'), findsOneWidget);
      expect(find.text('Leave'), findsOneWidget);
    });

    testWidgets('driver add form validates and creates a new user account', (
      WidgetTester tester,
    ) async {
      final _FleetApi api = _FleetApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'fleet-token'),
      );

      await tester.pumpWidget(
        _wrap(AdminDriverListScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();

      await _tapVisible(tester, find.byKey(const Key('add_driver_button')));
      await tester.pumpAndSettle();
      expect(find.text('Register New Driver'), findsOneWidget);
      expect(find.byKey(const Key('driver_name_field')), findsOneWidget);

      await _tapVisible(tester, find.byKey(const Key('save_driver_button')));
      await tester.pumpAndSettle();
      expect(find.text('Full name is required.'), findsOneWidget);
      expect(find.text('Email is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);
      expect(find.text('Driver code is required.'), findsOneWidget);
      expect(find.text('Licence number is required.'), findsOneWidget);
      expect(
        harness.requests.where((http.Request r) => r.method == 'POST'),
        isEmpty,
      );

      await tester.enterText(
        find.byKey(const Key('driver_name_field')),
        'New Driver',
      );
      await tester.enterText(
        find.byKey(const Key('driver_email_field')),
        'bad-email',
      );
      await tester.enterText(
        find.byKey(const Key('driver_password_field')),
        'short',
      );
      await tester.enterText(
        find.byKey(const Key('driver_phone_field')),
        'abc',
      );
      await tester.enterText(
        find.byKey(const Key('driver_code_field')),
        'DRV-900',
      );
      await tester.enterText(
        find.byKey(const Key('driver_license_field')),
        'DL-900',
      );
      await tester.enterText(
        find.byKey(const Key('driver_expiry_field')),
        '2029-02-31',
      );
      await tester.enterText(
        find.byKey(const Key('driver_experience_field')),
        '61',
      );
      await _tapVisible(tester, find.byKey(const Key('save_driver_button')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(
        find.text('Password must be at least 8 characters.'),
        findsOneWidget,
      );
      expect(find.text('Enter a valid expiry date.'), findsOneWidget);
      expect(
        find.text('Experience must be a whole number between 0 and 60.'),
        findsOneWidget,
      );
      expect(
        find.text('Enter a valid phone number of up to 20 characters.'),
        findsOneWidget,
      );
      expect(
        harness.requests.where((http.Request r) => r.method == 'POST'),
        isEmpty,
      );

      await tester.enterText(
        find.byKey(const Key('driver_email_field')),
        'new.driver@example.test',
      );
      await tester.enterText(
        find.byKey(const Key('driver_password_field')),
        'Password@123',
      );
      await tester.enterText(
        find.byKey(const Key('driver_phone_field')),
        '9876543210',
      );
      await tester.enterText(
        find.byKey(const Key('driver_expiry_field')),
        '2030-01-01',
      );
      await tester.enterText(
        find.byKey(const Key('driver_experience_field')),
        '4',
      );
      await _tapVisible(
        tester,
        find.byKey(const Key('driver_status_dropdown')),
      );
      await tester.pumpAndSettle();
      await _tapMenuOption(tester, 'Leave');
      await _tapVisible(tester, find.byKey(const Key('save_driver_button')));
      await tester.pumpAndSettle();

      expect(find.text('Fleet Drivers'), findsOneWidget);
      expect(find.text('DRV-900'), findsOneWidget);
      expect(find.text('Driver DRV-900 created successfully.'), findsOneWidget);

      final http.Request post = harness.requests.firstWhere(
        (http.Request r) => r.method == 'POST',
      );
      expect(jsonDecode(post.body), <String, dynamic>{
        'driver_code': 'DRV-900',
        'license_number': 'DL-900',
        'license_expiry': '2030-01-01',
        'experience_years': 4,
        'availability_status': 'Leave',
        'name': 'New Driver',
        'email': 'new.driver@example.test',
        'password': 'Password@123',
        'phone': '9876543210',
        'status': 'Active',
      });
    });

    testWidgets('driver add form can link an existing user id', (
      WidgetTester tester,
    ) async {
      final _FleetApi api = _FleetApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'fleet-token'),
      );

      await tester.pumpWidget(
        _wrap(DriverFormScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('driver_account_mode_switch')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('driver_name_field')), findsNothing);
      expect(find.byKey(const Key('driver_user_id_field')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('driver_user_id_field')),
        '0',
      );
      await tester.enterText(
        find.byKey(const Key('driver_code_field')),
        'DRV-LINK',
      );
      await tester.enterText(
        find.byKey(const Key('driver_license_field')),
        'DL-LINK',
      );
      await _tapVisible(tester, find.byKey(const Key('save_driver_button')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid positive user ID.'), findsOneWidget);
      expect(harness.requests, isEmpty);

      await tester.enterText(
        find.byKey(const Key('driver_user_id_field')),
        '77',
      );
      await _tapVisible(tester, find.byKey(const Key('save_driver_button')));
      await tester.pumpAndSettle();

      expect(harness.requests, hasLength(1));
      expect(harness.requests.single.method, 'POST');
      expect(harness.requests.single.url.path, '/api/v1/admin/drivers');
      final Map<String, dynamic> body =
          jsonDecode(harness.requests.single.body) as Map<String, dynamic>;
      expect(body['user_id'], 77);
      expect(body['driver_code'], 'DRV-LINK');
      expect(body.containsKey('name'), isFalse);
      expect(body.containsKey('email'), isFalse);
      expect(body.containsKey('password'), isFalse);
    });

    testWidgets(
      'driver edit form shows read-only user and updates only profile fields',
      (WidgetTester tester) async {
        final _FleetApi api = _FleetApi.seeded();
        final _AuthHarness harness = _AuthHarness(
          api.handle,
          storage: _FakeStorage(token: 'fleet-token'),
        );

        await tester.pumpWidget(
          _wrap(AdminDriverListScreen(authService: harness.authService)),
        );
        await tester.pumpAndSettle();

        await _tapVisible(tester, find.byKey(const Key('edit_driver_2')));
        await tester.pumpAndSettle();
        expect(find.text('Update Driver Profile'), findsOneWidget);
        expect(find.text('Linked User Account (read-only)'), findsOneWidget);
        expect(find.text('Meera Nair'), findsOneWidget);
        expect(find.text('meera@example.test'), findsOneWidget);
        expect(find.byKey(const Key('driver_email_field')), findsNothing);

        await tester.enterText(
          find.byKey(const Key('driver_expiry_field')),
          '2031-01-15',
        );
        await tester.enterText(
          find.byKey(const Key('driver_experience_field')),
          '12',
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('driver_status_dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('On Trip').last);
        await tester.pumpAndSettle();
        await _tapVisible(tester, find.byKey(const Key('save_driver_button')));
        await tester.pumpAndSettle();

        expect(find.text('Fleet Drivers'), findsOneWidget);
        expect(find.text('2031-01-15'), findsOneWidget);
        expect(find.text('12 years'), findsOneWidget);
        expect(find.text('On Trip'), findsOneWidget);
        expect(
          find.text('Driver DRV-002 updated successfully.'),
          findsOneWidget,
        );

        final http.Request put = harness.requests.firstWhere(
          (http.Request r) => r.method == 'PUT',
        );
        expect(put.url.path, '/api/v1/admin/drivers/2');
        expect(jsonDecode(put.body), <String, dynamic>{
          'driver_code': 'DRV-002',
          'license_number': 'DL-002',
          'license_expiry': '2031-01-15',
          'experience_years': 12,
          'availability_status': 'On Trip',
        });
      },
    );

    testWidgets('driver list deactivates, activates and deletes with conflicts', (
      WidgetTester tester,
    ) async {
      final _FleetApi api = _FleetApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'fleet-token'),
      );

      await tester.pumpWidget(
        _wrap(AdminDriverListScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();

      await _tapVisible(tester, find.byKey(const Key('toggle_driver_1')));
      await tester.pumpAndSettle();
      expect(find.text('Deactivate driver?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Deactivate'));
      await tester.pumpAndSettle();
      expect(find.text('Driver DRV-001 was marked Inactive.'), findsOneWidget);
      expect(find.text('Not assigned'), findsNWidgets(3));
      final int putCount = harness.requests
          .where((http.Request r) => r.method == 'PUT')
          .length;
      expect(putCount, 1);
      expect(api.assignments, isEmpty);
      expect(api.buses.first['assigned_driver'], isNull);

      await _tapVisible(tester, find.byKey(const Key('toggle_driver_1')));
      await tester.pumpAndSettle();
      expect(find.text('Driver DRV-001 was marked Available.'), findsOneWidget);

      api.driversWithTrips.add(3);
      await _tapVisible(tester, find.byKey(const Key('delete_driver_3')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Driver cannot be deleted because they have associated trips. Deactivate the driver instead.',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('driver_card_3')),
        findsOneWidget,
      );

      api.driversWithTrips.remove(3);
      await _tapVisible(tester, find.byKey(const Key('delete_driver_3')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Driver DRV-003 deleted successfully.'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('driver_card_3')), findsNothing);
      expect(api.linkedUserCount, greaterThan(0));
    });
  });

  group('Driver assignment screen', () {
    testWidgets('loads active buses and available drivers then changes driver', (
      WidgetTester tester,
    ) async {
      final _FleetApi api = _FleetApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'fleet-token'),
      );

      await tester.pumpWidget(
        _wrap(DriverAssignmentScreen(authService: harness.authService)),
      );
      expect(find.text('Loading fleet assignment...'), findsOneWidget);
      await tester.pumpAndSettle();

      expect(find.text('Driver Assignment'), findsWidgets);
      expect(find.text('Available Drivers'), findsOneWidget);
      expect(find.text('Meera Nair'), findsOneWidget);
      expect(find.text('Arjun Kumar'), findsNothing);

      await _tapVisible(
        tester,
        find.byKey(const Key('assignment_bus_dropdown')),
      );
      await tester.pumpAndSettle();
      expect(find.text('TS-101 - City Express (40 seats)'), findsWidgets);
      expect(find.textContaining('TS-102'), findsNothing);
      expect(find.textContaining('TS-103'), findsNothing);
      await tester.tap(find.text('TS-101 - City Express (40 seats)').last);
      await tester.pumpAndSettle();

      expect(find.text('Current Assignment'), findsOneWidget);
      expect(find.text('Arjun Kumar (DRV-001)'), findsOneWidget);
      expect(find.byKey(const Key('remove_assignment_button')), findsOneWidget);
      expect(find.text('Change Driver'), findsOneWidget);

      await _tapVisible(
        tester,
        find.byKey(const Key('assignment_driver_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Meera Nair (DRV-002)').last);
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.byKey(const Key('assign_driver_button')));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Driver changed for bus TS-101. The previous driver is now Available.',
        ),
        findsOneWidget,
      );
      expect(find.text('Meera Nair (DRV-002)'), findsOneWidget);
      expect(find.text('Arjun Kumar'), findsOneWidget);

      final http.Request assign = harness.requests.firstWhere(
        (http.Request r) => r.method == 'POST',
      );
      expect(assign.url.path, '/api/v1/admin/buses/1/assign-driver');
      expect(jsonDecode(assign.body), <String, dynamic>{'driver_id': 2});
      expect(api.assignments[1], 2);
      expect(api.drivers[0]['availability_status'], 'Available');
      expect(api.drivers[1]['availability_status'], 'Assigned');
    });

    testWidgets(
      'assigns driver to unassigned active bus and removes assignment',
      (WidgetTester tester) async {
        final _FleetApi api = _FleetApi.seeded()..assignments.clear();
        api.drivers[0]['availability_status'] = 'Available';
        final _AuthHarness harness = _AuthHarness(
          api.handle,
          storage: _FakeStorage(token: 'fleet-token'),
        );

        await tester.pumpWidget(
          _wrap(DriverAssignmentScreen(authService: harness.authService)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Arjun Kumar'), findsOneWidget);
        expect(find.text('Meera Nair'), findsOneWidget);

        await _tapVisible(
          tester,
          find.byKey(const Key('assignment_bus_dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('TS-101 - City Express (40 seats)').last);
        await tester.pumpAndSettle();
        expect(find.text('Not assigned'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('assign_driver_button')),
            matching: find.text('Assign Driver'),
          ),
          findsOneWidget,
        );

        await _tapVisible(
          tester,
          find.byKey(const Key('assignment_driver_dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Meera Nair (DRV-002)').last);
        await tester.pumpAndSettle();
        await _tapVisible(
          tester,
          find.byKey(const Key('assign_driver_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Driver assigned to bus TS-101.'), findsOneWidget);
        expect(find.text('Meera Nair (DRV-002)'), findsOneWidget);

        await _tapVisible(
          tester,
          find.byKey(const Key('remove_assignment_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Remove driver assignment?'), findsOneWidget);
        await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
        await tester.pumpAndSettle();
        expect(
          harness.requests.where((http.Request r) => r.method == 'DELETE'),
          isEmpty,
        );

        await _tapVisible(
          tester,
          find.byKey(const Key('remove_assignment_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
        await tester.pumpAndSettle();

        expect(
          find.text('Driver assignment removed from bus TS-101.'),
          findsOneWidget,
        );
        expect(find.text('Not assigned'), findsOneWidget);
        expect(find.byKey(const Key('remove_assignment_button')), findsNothing);
        final http.Request delete = harness.requests.firstWhere(
          (http.Request r) => r.method == 'DELETE',
        );
        expect(delete.url.path, '/api/v1/admin/buses/1/assign-driver');
        expect(api.assignments, isEmpty);
        expect(api.drivers[1]['availability_status'], 'Available');
      },
    );

    testWidgets(
      'shows empty states when no active buses or available drivers exist',
      (WidgetTester tester) async {
        final _FleetApi api = _FleetApi.seeded()..assignments.clear();
        api.buses[0]['status'] = 'Maintenance';
        api.drivers[0]['availability_status'] = 'On Trip';
        api.drivers[1]['availability_status'] = 'Leave';
        api.drivers[2]['availability_status'] = 'Inactive';
        final _AuthHarness harness = _AuthHarness(
          api.handle,
          storage: _FakeStorage(token: 'fleet-token'),
        );

        await tester.pumpWidget(
          _wrap(DriverAssignmentScreen(authService: harness.authService)),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'No active buses are available for assignment. Add a bus or set an existing bus to Active first.',
          ),
          findsOneWidget,
        );
        expect(
          find.text('No drivers are currently available.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'assignment shows conflict error and recovers from load error',
      (WidgetTester tester) async {
        final _FleetApi api = _FleetApi.seeded()..assignments.clear();
        api.drivers[0]['availability_status'] = 'Available';
        bool failLoad = true;
        bool failAssign = true;
        final _AuthHarness harness = _AuthHarness((http.Request request) async {
          if (failLoad) {
            failLoad = false;
            return _jsonResponse(_error('Temporary failure', 500), status: 500);
          }
          if (request.method == 'POST' &&
              request.url.path.endsWith('/assign-driver') &&
              failAssign) {
            failAssign = false;
            return _jsonResponse(
              _error('Driver is already assigned to another bus.', 409),
              status: 409,
            );
          }
          return api.handle(request);
        }, storage: _FakeStorage(token: 'fleet-token'));

        await tester.pumpWidget(
          _wrap(DriverAssignmentScreen(authService: harness.authService)),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('The server encountered an error. Please try again later.'),
          findsOneWidget,
        );

        await _tapVisible(tester, find.text('Retry'));
        await tester.pumpAndSettle();
        expect(find.text('Driver Assignment'), findsWidgets);

        await _tapVisible(
          tester,
          find.byKey(const Key('assignment_bus_dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('TS-101 - City Express (40 seats)').last);
        await tester.pumpAndSettle();
        await _tapVisible(
          tester,
          find.byKey(const Key('assignment_driver_dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Arjun Kumar (DRV-001)').last);
        await tester.pumpAndSettle();
        await _tapVisible(
          tester,
          find.byKey(const Key('assign_driver_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Driver is already assigned to another bus.'),
          findsOneWidget,
        );
        expect(api.assignments, isEmpty);
      },
    );

    testWidgets('assignment 401 clears token and redirects to login', (
      WidgetTester tester,
    ) async {
      final _FakeStorage storage = _FakeStorage(token: 'expired-token');
      final _AuthHarness harness = _AuthHarness(
        (http.Request request) async =>
            _jsonResponse(_error('Unauthenticated.', 401), status: 401),
        storage: storage,
      );

      await tester.pumpWidget(
        _wrap(DriverAssignmentScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(
        find.text('Your session has expired. Please log in again.'),
        findsOneWidget,
      );
      expect(storage.token, isNull);
    });
  });

  group('Fleet screens narrow layout', () {
    testWidgets(
      'bus, driver, assignment and form screens avoid overflow at 320px',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final _FleetApi api = _FleetApi.seeded();
        final _AuthHarness harness = _AuthHarness(
          api.handle,
          storage: _FakeStorage(token: 'fleet-token'),
        );

        final List<Widget> screens = <Widget>[
          AdminBusListScreen(authService: harness.authService),
          AdminDriverListScreen(authService: harness.authService),
          DriverAssignmentScreen(authService: harness.authService),
          BusFormScreen(authService: harness.authService),
          DriverFormScreen(authService: harness.authService),
        ];

        for (final Widget screen in screens) {
          await tester.pumpWidget(_wrap(screen));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}

Widget _wrap(Widget child) {
  return MaterialApp(theme: AppTheme.lightTheme, home: child);
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  expect(finder, findsWidgets);
  await Scrollable.ensureVisible(tester.element(finder.first), alignment: 0.5);
  await tester.pumpAndSettle();
  if (finder.hitTestable().evaluate().isEmpty) {
    final ScrollableState scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    final Size viewSize =
        tester.view.physicalSize / tester.view.devicePixelRatio;
    final Rect rect = tester.getRect(finder.first);
    final double target = (scrollable.position.pixels +
            rect.center.dy -
            viewSize.height / 2)
        .clamp(
          scrollable.position.minScrollExtent,
          scrollable.position.maxScrollExtent,
        );
    scrollable.position.jumpTo(target);
    await tester.pumpAndSettle();
  }
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

Future<void> _tapMenuOption(WidgetTester tester, String label) async {
  final Finder option = find.text(label).hitTestable().last;
  await tester.tap(option);
  await tester.pumpAndSettle();
}

http.Response _jsonResponse(Map<String, dynamic> body, {int status = 200}) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: <String, String>{'content-type': 'application/json'},
  );
}

Map<String, dynamic> _success(dynamic data, {String message = 'Success'}) {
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

Map<String, dynamic> _userJson({
  int id = 1,
  String name = 'Fleet Admin',
  String email = 'admin@example.test',
  List<String> roleNames = const <String>['Admin'],
}) {
  return <String, dynamic>{
    'id': id,
    'name': name,
    'email': email,
    'phone': '+91 90000 00000',
    'status': 'Active',
    'roles': <Map<String, dynamic>>[
      for (int index = 0; index < roleNames.length; index++)
        <String, dynamic>{'id': index + 1, 'name': roleNames[index]},
    ],
  };
}

User _adminUser() => User.fromJson(_userJson());

Map<String, dynamic> _driverUserJson({
  int id = 11,
  String name = 'Arjun Kumar',
  String email = 'arjun@example.test',
  String? phone = '+91 90000 10001',
  String? status = 'Active',
}) {
  return <String, dynamic>{
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'status': status,
  };
}

Map<String, dynamic> _busJson({
  int id = 1,
  String number = 'TS-101',
  String? name = 'City Express',
  int capacity = 40,
  String? type = 'AC Seater',
  String status = 'Active',
  Map<String, dynamic>? assignedDriver,
}) {
  return <String, dynamic>{
    'id': id,
    'bus_number': number,
    'bus_name': name,
    'capacity': capacity,
    'bus_type': type,
    'status': status,
    'created_at': '2026-12-30T00:00:00.000000Z',
    'assigned_driver': assignedDriver,
  };
}

Map<String, dynamic> _driverSummaryJson() {
  return <String, dynamic>{
    'id': 1,
    'user_id': 11,
    'driver_code': 'DRV-001',
    'license_number': 'DL-001',
    'license_expiry': '2029-12-31',
    'experience_years': 6,
    'availability_status': 'Assigned',
    'user': _driverUserJson(),
  };
}

Map<String, dynamic> _busSummaryJson() {
  return <String, dynamic>{
    'id': 1,
    'bus_number': 'TS-101',
    'bus_name': 'City Express',
    'capacity': 40,
    'bus_type': 'AC Seater',
    'status': 'Active',
  };
}

Map<String, dynamic> _driverJson({
  int id = 1,
  String code = 'DRV-001',
  String status = 'Assigned',
  String? expiry = '2029-12-31',
  int? experience = 6,
  Map<String, dynamic>? user = const <String, dynamic>{},
  Map<String, dynamic>? assignedBus,
}) {
  final bool useDefaultUser = identical(user, const <String, dynamic>{});
  return <String, dynamic>{
    'id': id,
    'user_id': 11,
    'driver_code': code,
    'license_number': 'DL-001',
    'license_expiry': expiry,
    'experience_years': experience,
    'availability_status': status,
    'created_at': '2026-12-30T00:00:00.000000Z',
    'user': useDefaultUser ? _driverUserJson() : user,
    'assigned_bus': assignedBus,
  };
}

class _FakeStorage implements AuthStorageService {
  _FakeStorage({this.token});

  String? token;

  @override
  Future<void> saveToken(String token) async {
    this.token = token;
  }

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> deleteToken() async {
    token = null;
  }
}

class _AuthHarness {
  _AuthHarness(this.handler, {_FakeStorage? storage})
    : storage = storage ?? _FakeStorage() {
    final MockClient client = MockClient((http.Request request) async {
      requests.add(request);
      return handler(request);
    });
    authService = AuthService(
      apiService: ApiService(
        client: client,
        baseUrl: _baseUrl,
        timeout: _timeout,
      ),
      storage: this.storage,
    );
  }

  final Future<http.Response> Function(http.Request request) handler;
  final _FakeStorage storage;
  final List<http.Request> requests = <http.Request>[];
  late final AuthService authService;
}

/// In-memory test double mirroring the Day 12 Laravel admin fleet API.
class _FleetApi {
  _FleetApi({
    List<Map<String, dynamic>>? buses,
    List<Map<String, dynamic>>? drivers,
    Map<int, int>? initialAssignments,
  }) : buses = buses ?? <Map<String, dynamic>>[],
       drivers = drivers ?? <Map<String, dynamic>>[],
       assignments = initialAssignments ?? <int, int>{};

  factory _FleetApi.seeded() {
    final _FleetApi api = _FleetApi(
      buses: <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'bus_number': 'TS-101',
          'bus_name': 'City Express',
          'capacity': 40,
          'bus_type': 'AC Seater',
          'status': 'Active',
          'created_at': '2026-12-30T00:00:00.000000Z',
        },
        <String, dynamic>{
          'id': 2,
          'bus_number': 'TS-102',
          'bus_name': 'Hill Runner',
          'capacity': 30,
          'bus_type': 'Non-AC Seater',
          'status': 'Maintenance',
          'created_at': '2026-12-30T00:00:00.000000Z',
        },
        <String, dynamic>{
          'id': 3,
          'bus_number': 'TS-103',
          'bus_name': 'Metro Shuttle',
          'capacity': 35,
          'bus_type': 'AC Seater',
          'status': 'Inactive',
          'created_at': '2026-12-30T00:00:00.000000Z',
        },
      ],
      drivers: <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'user_id': 11,
          'driver_code': 'DRV-001',
          'license_number': 'DL-001',
          'license_expiry': '2029-12-31',
          'experience_years': 6,
          'availability_status': 'Assigned',
          'created_at': '2026-12-30T00:00:00.000000Z',
          'user': _driverUserJson(),
        },
        <String, dynamic>{
          'id': 2,
          'user_id': 12,
          'driver_code': 'DRV-002',
          'license_number': 'DL-002',
          'license_expiry': '2028-06-30',
          'experience_years': 4,
          'availability_status': 'Available',
          'created_at': '2026-12-30T00:00:00.000000Z',
          'user': _driverUserJson(
            id: 12,
            name: 'Meera Nair',
            email: 'meera@example.test',
            phone: '+91 90000 10002',
          ),
        },
        <String, dynamic>{
          'id': 3,
          'user_id': 13,
          'driver_code': 'DRV-003',
          'license_number': 'DL-003',
          'license_expiry': '2027-05-31',
          'experience_years': 8,
          'availability_status': 'Leave',
          'created_at': '2026-12-30T00:00:00.000000Z',
          'user': _driverUserJson(
            id: 13,
            name: 'Ravi Teja',
            email: 'ravi@example.test',
            phone: '+91 90000 10003',
          ),
        },
      ],
      initialAssignments: <int, int>{1: 1},
    );
    api._nextBusId = 4;
    api._nextDriverId = 4;
    api._nextUserId = 14;
    api.linkedUserCount = 3;
    return api;
  }

  final List<Map<String, dynamic>> buses;
  final List<Map<String, dynamic>> drivers;
  final Map<int, int> assignments;
  final Set<int> busesWithTrips = <int>{};
  final Set<int> driversWithTrips = <int>{};
  int _nextBusId = 1;
  int _nextDriverId = 1;
  int _nextUserId = 1;
  int linkedUserCount = 0;

  List<Map<String, dynamic>> busList() =>
      buses.map(_busPayload).toList(growable: false);

  List<Map<String, dynamic>> driverList() =>
      drivers.map(_driverPayload).toList(growable: false);

  Map<String, dynamic> _busPayload(Map<String, dynamic> bus) {
    final int? driverId = assignments[bus['id'] as int];
    Map<String, dynamic>? driver;
    if (driverId != null) {
      for (final Map<String, dynamic> candidate in drivers) {
        if (candidate['id'] == driverId) {
          driver = candidate;
          break;
        }
      }
    }
    return <String, dynamic>{
      ...bus,
      'assigned_driver': driver == null ? null : _driverSummary(driver),
    };
  }

  Map<String, dynamic> _driverPayload(Map<String, dynamic> driver) {
    int? busId;
    for (final MapEntry<int, int> entry in assignments.entries) {
      if (entry.value == driver['id']) {
        busId = entry.key;
        break;
      }
    }
    Map<String, dynamic>? bus;
    if (busId != null) {
      for (final Map<String, dynamic> candidate in buses) {
        if (candidate['id'] == busId) {
          bus = candidate;
          break;
        }
      }
    }
    return <String, dynamic>{
      ...driver,
      'assigned_bus': bus == null ? null : _busSummary(bus),
    };
  }

  Map<String, dynamic> _driverSummary(Map<String, dynamic> driver) {
    return <String, dynamic>{
      'id': driver['id'],
      'user_id': driver['user_id'],
      'driver_code': driver['driver_code'],
      'license_number': driver['license_number'],
      'license_expiry': driver['license_expiry'],
      'experience_years': driver['experience_years'],
      'availability_status': driver['availability_status'],
      'user': driver['user'],
    };
  }

  Map<String, dynamic> _busSummary(Map<String, dynamic> bus) {
    return <String, dynamic>{
      'id': bus['id'],
      'bus_number': bus['bus_number'],
      'bus_name': bus['bus_name'],
      'capacity': bus['capacity'],
      'bus_type': bus['bus_type'],
      'status': bus['status'],
    };
  }

  int? _busIndex(int id) =>
      buses.indexWhere((Map<String, dynamic> bus) => bus['id'] == id);

  int? _driverIndex(int id) =>
      drivers.indexWhere((Map<String, dynamic> d) => d['id'] == id);

  Future<http.Response> handle(http.Request request) async {
    final String path = request.url.path.replaceFirst('/api/v1/admin', '');
    final String method = request.method;
    final Map<String, dynamic> body = request.body.trim().isEmpty
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(
            jsonDecode(request.body) as Map<String, dynamic>,
          );

    if (path == '/buses' && method == 'GET') {
      return _jsonResponse(
        _success(busList(), message: 'Buses retrieved successfully.'),
      );
    }
    if (path == '/buses' && method == 'POST') {
      final String number = (body['bus_number'] as String? ?? '').trim();
      if (buses.any(
        (Map<String, dynamic> bus) => bus['bus_number'] == number,
      )) {
        return _jsonResponse(
          _error(
            'Validation failed.',
            422,
            errors: <String, dynamic>{
              'bus_number': <String>['The bus number has already been taken.'],
            },
          ),
          status: 422,
        );
      }
      final Map<String, dynamic> bus = <String, dynamic>{
        'id': _nextBusId++,
        'bus_number': number,
        'bus_name': body['bus_name'],
        'capacity': body['capacity'] is num
            ? (body['capacity'] as num).toInt()
            : int.parse('${body['capacity']}'),
        'bus_type': body['bus_type'],
        'status': body['status'] ?? 'Active',
        'created_at': '2026-12-30T00:00:00.000000Z',
      };
      buses.add(bus);
      return _jsonResponse(
        _success(_busPayload(bus), message: 'Bus created successfully.'),
        status: 201,
      );
    }

    final RegExpMatch? busAssign = RegExp(
      r'^/buses/(\d+)/assign-driver$',
    ).firstMatch(path);
    if (busAssign != null) {
      final int busId = int.parse(busAssign.group(1)!);
      final int? busIndex = _busIndex(busId);
      if (busIndex == null) {
        return _jsonResponse(_error('Bus not found.', 404), status: 404);
      }
      final Map<String, dynamic> bus = buses[busIndex];
      if (method == 'POST') {
        final int? driverId = (body['driver_id'] as num?)?.toInt();
        if (driverId == null) {
          return _jsonResponse(
            _error(
              'Validation failed.',
              422,
              errors: <String, dynamic>{
                'driver_id': <String>['The driver id field is required.'],
              },
            ),
            status: 422,
          );
        }
        final int? driverIndex = _driverIndex(driverId);
        if (driverIndex == null) {
          return _jsonResponse(
            _error(
              'Validation failed.',
              422,
              errors: <String, dynamic>{
                'driver_id': <String>['The selected driver id is invalid.'],
              },
            ),
            status: 422,
          );
        }
        if ('${bus['status']}'.toLowerCase() != 'active') {
          return _jsonResponse(
            _error('Only active buses can receive a driver assignment.', 409),
            status: 409,
          );
        }
        final int? currentDriverId = assignments[busId];
        if (currentDriverId == driverId) {
          return _jsonResponse(
            _error('Driver is already assigned to this bus.', 409),
            status: 409,
          );
        }
        if (assignments.values.contains(driverId)) {
          return _jsonResponse(
            _error('Driver is already assigned to another bus.', 409),
            status: 409,
          );
        }
        final Map<String, dynamic> driver = drivers[driverIndex];
        if ('${driver['availability_status']}'.toLowerCase() != 'available') {
          return _jsonResponse(
            _error('Only available drivers can be assigned.', 409),
            status: 409,
          );
        }
        if (currentDriverId != null) {
          final int? previousIndex = _driverIndex(currentDriverId);
          if (previousIndex != null &&
              '${drivers[previousIndex]['availability_status']}'
                      .toLowerCase() ==
                  'assigned') {
            drivers[previousIndex]['availability_status'] = 'Available';
          }
        }
        assignments[busId] = driverId;
        driver['availability_status'] = 'Assigned';
        return _jsonResponse(
          _success(_busPayload(bus), message: 'Driver assigned successfully.'),
        );
      }
      if (method == 'DELETE') {
        final int? currentDriverId = assignments.remove(busId);
        if (currentDriverId == null) {
          return _jsonResponse(
            _error('No driver is assigned to this bus.', 404),
            status: 404,
          );
        }
        final int? driverIndex = _driverIndex(currentDriverId);
        if (driverIndex != null &&
            '${drivers[driverIndex]['availability_status']}'.toLowerCase() ==
                'assigned') {
          drivers[driverIndex]['availability_status'] = 'Available';
        }
        return _jsonResponse(
          _success(
            _busPayload(bus),
            message: 'Driver assignment removed successfully.',
          ),
        );
      }
    }

    final RegExpMatch? busMatch = RegExp(r'^/buses/(\d+)$').firstMatch(path);
    if (busMatch != null) {
      final int busId = int.parse(busMatch.group(1)!);
      final int? index = _busIndex(busId);
      if (index == null) {
        return _jsonResponse(_error('Bus not found.', 404), status: 404);
      }
      final Map<String, dynamic> bus = buses[index];
      if (method == 'GET') {
        return _jsonResponse(
          _success(_busPayload(bus), message: 'Bus retrieved successfully.'),
        );
      }
      if (method == 'PUT') {
        for (final String field in <String>[
          'bus_number',
          'bus_name',
          'capacity',
          'bus_type',
          'status',
        ]) {
          if (body.containsKey(field)) {
            bus[field] = field == 'capacity' && body[field] is num
                ? (body[field] as num).toInt()
                : body[field];
          }
        }
        if (body.containsKey('status') &&
            '${body['status']}'.toLowerCase() != 'active') {
          final int? previousDriverId = assignments.remove(busId);
          if (previousDriverId != null) {
            final int? driverIndex = _driverIndex(previousDriverId);
            if (driverIndex != null &&
                '${drivers[driverIndex]['availability_status']}'
                        .toLowerCase() ==
                    'assigned') {
              drivers[driverIndex]['availability_status'] = 'Available';
            }
          }
        }
        return _jsonResponse(
          _success(_busPayload(bus), message: 'Bus updated successfully.'),
        );
      }
      if (method == 'DELETE') {
        if (busesWithTrips.contains(busId)) {
          return _jsonResponse(
            _error(
              'Bus cannot be deleted because it has associated trips. Deactivate the bus instead.',
              409,
            ),
            status: 409,
          );
        }
        if (assignments.containsKey(busId)) {
          return _jsonResponse(
            _error(
              'Bus cannot be deleted while a driver is assigned. Remove the assignment first.',
              409,
            ),
            status: 409,
          );
        }
        buses.removeAt(index);
        return _jsonResponse(
          _success(null, message: 'Bus deleted successfully.'),
        );
      }
    }

    if (path == '/drivers' && method == 'GET') {
      return _jsonResponse(
        _success(driverList(), message: 'Drivers retrieved successfully.'),
      );
    }
    if (path == '/drivers' && method == 'POST') {
      if (body.containsKey('user_id')) {
        final int userId = (body['user_id'] as num).toInt();
        if (drivers.any((Map<String, dynamic> d) => d['user_id'] == userId)) {
          return _jsonResponse(
            _error(
              'Validation failed.',
              422,
              errors: <String, dynamic>{
                'user_id': <String>['The user id has already been taken.'],
              },
            ),
            status: 422,
          );
        }
        linkedUserCount += 1;
        final Map<String, dynamic> driver = <String, dynamic>{
          'id': _nextDriverId++,
          'user_id': userId,
          'driver_code': body['driver_code'],
          'license_number': body['license_number'],
          'license_expiry': body['license_expiry'],
          'experience_years': body['experience_years'],
          'availability_status': body['availability_status'] ?? 'Available',
          'created_at': '2026-12-30T00:00:00.000000Z',
          'user': <String, dynamic>{
            'id': userId,
            'name': 'Linked User $userId',
            'email': 'user$userId@example.test',
            'phone': null,
            'status': 'Active',
          },
        };
        drivers.add(driver);
        return _jsonResponse(
          _success(
            _driverPayload(driver),
            message: 'Driver created successfully.',
          ),
          status: 201,
        );
      }
      final String email = '${body['email']}'.toLowerCase();
      if (drivers.any(
        (Map<String, dynamic> d) =>
            '${(d['user'] as Map<String, dynamic>?)?['email']}'.toLowerCase() ==
            email,
      )) {
        return _jsonResponse(
          _error(
            'Validation failed.',
            422,
            errors: <String, dynamic>{
              'email': <String>['The email has already been taken.'],
            },
          ),
          status: 422,
        );
      }
      linkedUserCount += 1;
      final int userId = _nextUserId++;
      final Map<String, dynamic> driver = <String, dynamic>{
        'id': _nextDriverId++,
        'user_id': userId,
        'driver_code': body['driver_code'],
        'license_number': body['license_number'],
        'license_expiry': body['license_expiry'],
        'experience_years': body['experience_years'],
        'availability_status': body['availability_status'] ?? 'Available',
        'created_at': '2026-12-30T00:00:00.000000Z',
        'user': <String, dynamic>{
          'id': userId,
          'name': body['name'],
          'email': body['email'],
          'phone': body['phone'],
          'status': body['status'] ?? 'Active',
        },
      };
      drivers.add(driver);
      return _jsonResponse(
        _success(
          _driverPayload(driver),
          message: 'Driver created successfully.',
        ),
        status: 201,
      );
    }

    final RegExpMatch? driverMatch = RegExp(
      r'^/drivers/(\d+)$',
    ).firstMatch(path);
    if (driverMatch != null) {
      final int driverId = int.parse(driverMatch.group(1)!);
      final int? index = _driverIndex(driverId);
      if (index == null) {
        return _jsonResponse(_error('Driver not found.', 404), status: 404);
      }
      final Map<String, dynamic> driver = drivers[index];
      if (method == 'GET') {
        return _jsonResponse(
          _success(
            _driverPayload(driver),
            message: 'Driver retrieved successfully.',
          ),
        );
      }
      if (method == 'PUT') {
        if (body['availability_status'] == 'Assigned' &&
            !assignments.values.contains(driverId)) {
          return _jsonResponse(
            _error(
              'Validation failed.',
              422,
              errors: <String, dynamic>{
                'availability_status': <String>[
                  'Assigned status is managed by bus assignment.',
                ],
              },
            ),
            status: 422,
          );
        }
        for (final String field in <String>[
          'driver_code',
          'license_number',
          'license_expiry',
          'experience_years',
          'availability_status',
        ]) {
          if (body.containsKey(field)) {
            driver[field] = body[field];
          }
        }
        if (body.containsKey('availability_status') &&
            body['availability_status'] != 'Assigned') {
          assignments.removeWhere(
            (int busId, int assignedDriverId) => assignedDriverId == driverId,
          );
        }
        return _jsonResponse(
          _success(
            _driverPayload(driver),
            message: 'Driver updated successfully.',
          ),
        );
      }
      if (method == 'DELETE') {
        if (driversWithTrips.contains(driverId)) {
          return _jsonResponse(
            _error(
              'Driver cannot be deleted because they have associated trips. Deactivate the driver instead.',
              409,
            ),
            status: 409,
          );
        }
        if (assignments.values.contains(driverId)) {
          return _jsonResponse(
            _error(
              'Driver cannot be deleted while assigned to a bus. Remove the assignment first.',
              409,
            ),
            status: 409,
          );
        }
        drivers.removeAt(index);
        return _jsonResponse(
          _success(null, message: 'Driver deleted successfully.'),
        );
      }
    }

    return _jsonResponse(_error('Not found', 404), status: 404);
  }
}
