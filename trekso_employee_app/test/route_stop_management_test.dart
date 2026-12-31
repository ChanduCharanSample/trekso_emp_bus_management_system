import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:trekso_employee_app/core/app_theme.dart';
import 'package:trekso_employee_app/models/bus_route.dart';
import 'package:trekso_employee_app/models/user.dart';
import 'package:trekso_employee_app/screens/admin_dashboard_screen.dart';
import 'package:trekso_employee_app/screens/admin_route_list_screen.dart';
import 'package:trekso_employee_app/screens/employee_route_list_screen.dart';
import 'package:trekso_employee_app/screens/home_screen.dart';
import 'package:trekso_employee_app/screens/login_screen.dart';
import 'package:trekso_employee_app/screens/route_details_screen.dart';
import 'package:trekso_employee_app/screens/route_form_screen.dart';
import 'package:trekso_employee_app/screens/stop_form_screen.dart';
import 'package:trekso_employee_app/screens/stop_management_screen.dart';
import 'package:trekso_employee_app/services/api_service.dart';
import 'package:trekso_employee_app/services/auth_service.dart';
import 'package:trekso_employee_app/services/auth_storage_service.dart';

const String _baseUrl = 'http://test.local/api/v1';
const Duration _timeout = Duration(seconds: 2);

void main() {
  group('Route and stop models', () {
    test('BusRoute parses admin payload, sorts stops and exposes helpers', () {
      final Map<String, dynamic> payload = _adminRouteJson(
        stops: <Map<String, dynamic>>[
          _stopJson(
            id: 2,
            stopName: 'Suryapet',
            address: 'Highway Plaza, Suryapet',
            stopOrder: 2,
            isPickup: true,
            isDrop: true,
          ),
          _stopJson(
            id: 1,
            stopName: 'Miyapur',
            address: 'Miyapur Road, Hyderabad',
            stopOrder: 1,
            isPickup: true,
            isDrop: false,
          ),
        ],
      );

      final BusRoute route = BusRoute.fromJson(payload);
      expect(route.id, 1);
      expect(route.routeName, 'Hyderabad to Vijayawada');
      expect(route.routeCode, 'RT-HYD-VJA');
      expect(route.startLocation, 'Hyderabad');
      expect(route.endLocation, 'Vijayawada');
      expect(route.description, 'Express route');
      expect(route.estimatedDuration, 180);
      expect(route.durationLabel, '180 minutes');
      expect(route.status, 'Active');
      expect(route.isActive, isTrue);
      expect(route.statusLabel, 'Active');
      expect(route.tripsCount, 2);
      expect(route.stopsCount, 2);
      expect(route.routePath, 'Hyderabad → Vijayawada');
      expect(route.nextStopOrder, 3);
      expect(route.stops.map((RouteStop s) => s.stopName), <String>[
        'Miyapur',
        'Suryapet',
      ]);
      expect(route.stops.first.isPickupPoint, isTrue);
      expect(route.stops.first.isDropPoint, isFalse);
      expect(route.stops.first.availabilityLabel, 'Pickup only');
      expect(route.stops.last.availabilityLabel, 'Pickup & drop');
      expect(route.stops.last.routeStopId, 2);
    });

    test('BusRoute parses employee payload and availability labels', () {
      final BusRoute route = BusRoute.fromJson(<String, dynamic>{
        'id': 7,
        'route_name': 'Guntur to Tenali',
        'route_code': 'RT-GNT-TNL',
        'start_location': 'Guntur',
        'end_location': 'Tenali',
        'description': null,
        'status': 'active',
        'stops': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 10,
            'stop_id': 10,
            'stop_name': 'Brodipet',
            'address': 'Brodipet Main Road, Guntur',
            'stop_order': 1,
            'is_pickup_point': true,
            'is_drop_point': true,
          },
          <String, dynamic>{
            'id': 11,
            'stop_id': 11,
            'stop_name': 'Lakshmipuram',
            'address': 'Lakshmipuram, Guntur',
            'stop_order': 2,
            'is_pickup_point': false,
            'is_drop_point': false,
          },
        ],
      });

      expect(route.isActive, isTrue);
      expect(route.description, isNull);
      expect(route.estimatedDuration, isNull);
      expect(route.durationLabel, 'Not provided');
      expect(route.stopsCount, 2);
      expect(route.tripsCount, 0);
      expect(route.nextStopOrder, 3);
      expect(route.stops.first.availabilityLabel, 'Pickup & drop');
      expect(
        route.stops.last.availabilityLabel,
        'Unavailable for pickup and drop',
      );
      expect(
        BusRoute.fromJson(<String, dynamic>{
          ...route.toTestJson(),
          'status': 'inactive',
        }).statusLabel,
        'Inactive',
      );
    });

    test(
      'RouteStop exposes availability labels and rejects malformed data',
      () {
        RouteStop parse({required bool pickup, required bool drop}) =>
            RouteStop.fromJson(
              _stopJson(
                id: 1,
                stopName: 'Miyapur',
                address: 'Miyapur Road',
                stopOrder: 1,
                isPickup: pickup,
                isDrop: drop,
              ),
            );

        expect(
          parse(pickup: true, drop: true).availabilityLabel,
          'Pickup & drop',
        );
        expect(
          parse(pickup: true, drop: false).availabilityLabel,
          'Pickup only',
        );
        expect(parse(pickup: false, drop: true).availabilityLabel, 'Drop only');
        expect(
          parse(pickup: false, drop: false).availabilityLabel,
          'Unavailable for pickup and drop',
        );

        expect(
          () =>
              BusRoute.fromJson(<String, dynamic>{'id': 1, 'route_name': 'X'}),
          throwsFormatException,
        );
        expect(
          () => BusRoute.fromJson(<String, dynamic>{
            'id': 1,
            'route_name': 'Route',
            'route_code': 'RT-1',
            'start_location': 'A',
            'end_location': 'B',
            'stops': 'invalid',
          }),
          throwsFormatException,
        );
        expect(
          () => RouteStop.fromJson(<String, dynamic>{
            'id': 1,
            'stop_name': 'Miyapur',
            'address': '',
            'stop_order': 1,
          }),
          throwsFormatException,
        );
      },
    );
  });

  group('Route AuthService and HTTP transport', () {
    test(
      'route and stop service methods use expected paths and payloads',
      () async {
        final _RouteApi api = _RouteApi.seeded();
        final _AuthHarness harness = _AuthHarness(
          api.handle,
          storage: _FakeStorage(token: 'route-token'),
        );

        final List<BusRoute> routes = await harness.authService.fetchRoutes();
        expect(routes, hasLength(3));
        expect(routes.first.stops, hasLength(2));

        final BusRoute route = await harness.authService.fetchRoute(1);
        expect(route.routeCode, 'RT-HYD-VJA');

        final BusRoute created = await harness.authService
            .createRoute(<String, dynamic>{
              'route_name': 'Guntur to Macherla',
              'route_code': 'RT-GNT-MCL',
              'start_location': 'Guntur',
              'end_location': 'Macherla',
              'description': null,
              'estimated_duration': null,
            });
        expect(created.id, 4);
        expect(created.routeCode, 'RT-GNT-MCL');

        final BusRoute updated = await harness.authService
            .updateRoute(1, <String, dynamic>{
              'route_name': 'Hyderabad to Vijayawada Superfast',
              'route_code': 'RT-HYD-VJA',
              'start_location': 'Hyderabad',
              'end_location': 'Vijayawada',
              'description': 'Updated',
              'estimated_duration': 200,
            });
        expect(updated.routeName, 'Hyderabad to Vijayawada Superfast');

        final BusRoute patched = await harness.authService.updateRouteStatus(
          1,
          'Inactive',
        );
        expect(patched.isActive, isFalse);

        final List<RouteStop> stops = await harness.authService.fetchRouteStops(
          1,
        );
        expect(stops, hasLength(2));

        final RouteStop added = await harness.authService
            .addRouteStop(1, <String, dynamic>{
              'stop_name': 'Kodad',
              'address': 'Bus Stand, Kodad',
              'stop_order': 3,
              'is_pickup_point': false,
              'is_drop_point': true,
            });
        expect(added.id, 4);
        expect(added.stopOrder, 3);

        final RouteStop updatedStop = await harness.authService
            .updateRouteStop(1, 4, <String, dynamic>{
              'stop_name': 'Kodad Junction',
              'address': 'Bus Stand, Kodad',
              'stop_order': 2,
              'is_pickup_point': true,
              'is_drop_point': true,
            });
        expect(updatedStop.stopName, 'Kodad Junction');
        expect(updatedStop.stopOrder, 2);

        await harness.authService.removeRouteStop(1, 4);

        final List<BusRoute> employeeRoutes = await harness.authService
            .fetchEmployeeRoutes();
        expect(employeeRoutes, isNotEmpty);
        expect(employeeRoutes.every((BusRoute r) => r.isActive), isTrue);

        final List<http.Request> requests = harness.requests;
        expect(requests, hasLength(10));
        for (final http.Request request in requests) {
          expect(request.headers['Authorization'], 'Bearer route-token');
          expect(request.headers['Accept'], 'application/json');
        }
        expect(requests[0].method, 'GET');
        expect(requests[0].url.path, '/api/v1/admin/routes');
        expect(requests[1].method, 'GET');
        expect(requests[1].url.path, '/api/v1/admin/routes/1');
        expect(requests[2].method, 'POST');
        expect(requests[2].url.path, '/api/v1/admin/routes');
        expect(jsonDecode(requests[2].body), <String, dynamic>{
          'route_name': 'Guntur to Macherla',
          'route_code': 'RT-GNT-MCL',
          'start_location': 'Guntur',
          'end_location': 'Macherla',
          'description': null,
          'estimated_duration': null,
        });
        expect(requests[2].headers['Content-Type'], 'application/json');
        expect(requests[3].method, 'PUT');
        expect(requests[3].url.path, '/api/v1/admin/routes/1');
        expect(requests[4].method, 'PATCH');
        expect(requests[4].url.path, '/api/v1/admin/routes/1/status');
        expect(jsonDecode(requests[4].body), <String, dynamic>{
          'status': 'Inactive',
        });
        expect(requests[5].method, 'GET');
        expect(requests[5].url.path, '/api/v1/admin/routes/1/stops');
        expect(requests[6].method, 'POST');
        expect(requests[6].url.path, '/api/v1/admin/routes/1/stops');
        expect(jsonDecode(requests[6].body), <String, dynamic>{
          'stop_name': 'Kodad',
          'address': 'Bus Stand, Kodad',
          'stop_order': 3,
          'is_pickup_point': false,
          'is_drop_point': true,
        });
        expect(requests[7].method, 'PUT');
        expect(requests[7].url.path, '/api/v1/admin/routes/1/stops/4');
        expect(jsonDecode(requests[7].body), <String, dynamic>{
          'stop_name': 'Kodad Junction',
          'address': 'Bus Stand, Kodad',
          'stop_order': 2,
          'is_pickup_point': true,
          'is_drop_point': true,
        });
        expect(requests[8].method, 'DELETE');
        expect(requests[8].url.path, '/api/v1/admin/routes/1/stops/4');
        expect(requests[9].method, 'GET');
        expect(requests[9].url.path, '/api/v1/employee/routes');
      },
    );

    test('route service maps 401, 422 and 409 errors safely', () async {
      final _FakeStorage storage = _FakeStorage(token: 'expired-token');
      final _AuthHarness unauthorized = _AuthHarness(
        (http.Request request) async =>
            _jsonResponse(_error('Unauthenticated.', 401), status: 401),
        storage: storage,
      );
      await expectLater(
        unauthorized.authService.updateRouteStatus(1, 'Inactive'),
        throwsA(
          isA<ApiException>()
              .having(
                (ApiException e) => e.isUnauthorized,
                'isUnauthorized',
                true,
              )
              .having((ApiException e) => e.statusCode, 'statusCode', 401),
        ),
      );
      expect(storage.token, isNull);

      final _RouteApi api = _RouteApi.seeded();
      final _AuthHarness validation = _AuthHarness((
        http.Request request,
      ) async {
        if (request.method == 'POST' && request.url.path.endsWith('/stops')) {
          return _jsonResponse(
            _error(
              'Validation failed.',
              422,
              errors: <String, dynamic>{
                'stop_order': <String>[
                  'The stop order has already been taken on this route.',
                ],
              },
            ),
            status: 422,
          );
        }
        return api.handle(request);
      }, storage: _FakeStorage(token: 'token'));
      await expectLater(
        validation.authService.addRouteStop(1, <String, dynamic>{
          'stop_name': 'X',
          'address': 'Y',
          'stop_order': 1,
        }),
        throwsA(
          isA<ApiException>()
              .having(
                (ApiException e) => e.userMessage,
                'userMessage',
                'The stop order has already been taken on this route.',
              )
              .having(
                (ApiException e) => e.isValidationError,
                'isValidationError',
                true,
              ),
        ),
      );

      final _AuthHarness conflict = _AuthHarness(
        (http.Request request) async => _jsonResponse(
          _error(
            'Stop cannot be removed because it is referenced by existing bookings or boarding records on this route.',
            409,
          ),
          status: 409,
        ),
        storage: _FakeStorage(token: 'token'),
      );
      await expectLater(
        conflict.authService.removeRouteStop(1, 2),
        throwsA(
          isA<ApiException>().having(
            (ApiException e) => e.userMessage,
            'userMessage',
            contains('referenced by existing bookings'),
          ),
        ),
      );
    });
  });

  group('Admin route management screens', () {
    testWidgets('route list loads routes and stop summaries', (
      WidgetTester tester,
    ) async {
      final _RouteApi api = _RouteApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'route-token'),
      );

      await tester.pumpWidget(
        _wrap(AdminRouteListScreen(authService: harness.authService)),
      );
      expect(find.text('Loading routes...'), findsOneWidget);
      await tester.pumpAndSettle();

      expect(find.text('Route Management'), findsOneWidget);
      expect(find.text('Routes'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('route_card_1')),
        findsOneWidget,
      );
      expect(find.text('Hyderabad to Vijayawada'), findsOneWidget);
      expect(find.text('RT-HYD-VJA'), findsOneWidget);
      expect(find.text('Vijayawada to Guntur'), findsOneWidget);
      expect(find.text('RT-VJA-GNT'), findsOneWidget);
      expect(find.text('Inactive'), findsOneWidget);
      expect(find.text('1. Miyapur'), findsOneWidget);
      expect(find.text('2. Suryapet'), findsOneWidget);
      expect(find.text('2 configured'), findsOneWidget);
      expect(find.text('1 configured'), findsOneWidget);
      expect(find.text('0 configured'), findsOneWidget);
      expect(find.text('2 associated'), findsOneWidget);
    });

    testWidgets('route list shows empty, error and retry states', (
      WidgetTester tester,
    ) async {
      bool fail = true;
      final _RouteApi api = _RouteApi.seeded()..routes.clear();
      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        if (request.url.path.endsWith('/admin/routes') && fail) {
          fail = false;
          return _jsonResponse(_error('Temporary failure', 500), status: 500);
        }
        return api.handle(request);
      }, storage: _FakeStorage(token: 'route-token'));

      await tester.pumpWidget(
        _wrap(AdminRouteListScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('The server encountered an error. Please try again later.'),
        findsOneWidget,
      );

      await _tapVisible(tester, find.text('Retry'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'No routes found. Add your first route to start building the route network.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('add_first_route_button')), findsOneWidget);
    });

    testWidgets('route form validates, creates and surfaces duplicate code', (
      WidgetTester tester,
    ) async {
      final _RouteApi api = _RouteApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'route-token'),
      );

      await tester.pumpWidget(
        _wrap(AdminRouteListScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();

      await _tapVisible(tester, find.byKey(const Key('add_route_button')));
      await tester.pumpAndSettle();
      expect(find.text('Create New Route'), findsOneWidget);

      await _tapVisible(tester, find.byKey(const Key('save_route_button')));
      await tester.pumpAndSettle();
      expect(find.text('Route name is required.'), findsOneWidget);
      expect(find.text('Route code is required.'), findsOneWidget);
      expect(find.text('Starting point is required.'), findsOneWidget);
      expect(find.text('Destination is required.'), findsOneWidget);
      expect(
        harness.requests.where((http.Request r) => r.method == 'POST'),
        isEmpty,
      );

      await tester.enterText(
        find.byKey(const Key('route_name_field')),
        'Guntur to Macherla',
      );
      await tester.enterText(
        find.byKey(const Key('route_code_field')),
        'bad code!',
      );
      await tester.enterText(
        find.byKey(const Key('route_start_field')),
        'Guntur',
      );
      await tester.enterText(
        find.byKey(const Key('route_end_field')),
        'Macherla',
      );
      await tester.enterText(
        find.byKey(const Key('route_duration_field')),
        '0',
      );
      await _tapVisible(tester, find.byKey(const Key('save_route_button')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Route code may contain only letters, numbers, hyphens and underscores.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Estimated duration must be a whole number between 1 and 10000.',
        ),
        findsOneWidget,
      );
      expect(
        harness.requests.where((http.Request r) => r.method == 'POST'),
        isEmpty,
      );

      await tester.enterText(
        find.byKey(const Key('route_code_field')),
        'rt-gnt-mcl',
      );
      await tester.enterText(
        find.byKey(const Key('route_description_field')),
        'Daily evening service',
      );
      await tester.enterText(
        find.byKey(const Key('route_duration_field')),
        '75',
      );
      await _tapVisible(tester, find.byKey(const Key('save_route_button')));
      await tester.pumpAndSettle();

      expect(find.text('Route Management'), findsOneWidget);
      expect(
        find.text('Route RT-GNT-MCL created successfully.'),
        findsOneWidget,
      );
      expect(find.text('Guntur to Macherla'), findsOneWidget);

      final http.Request post = harness.requests.firstWhere(
        (http.Request r) => r.method == 'POST',
      );
      expect(post.url.path, '/api/v1/admin/routes');
      expect(jsonDecode(post.body), <String, dynamic>{
        'route_name': 'Guntur to Macherla',
        'route_code': 'RT-GNT-MCL',
        'start_location': 'Guntur',
        'end_location': 'Macherla',
        'description': 'Daily evening service',
        'estimated_duration': 75,
      });

      await _tapVisible(tester, find.byKey(const Key('add_route_button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('route_name_field')),
        'Duplicate Route',
      );
      await tester.enterText(
        find.byKey(const Key('route_code_field')),
        'rt-hyd-vja',
      );
      await tester.enterText(
        find.byKey(const Key('route_start_field')),
        'Hyderabad',
      );
      await tester.enterText(
        find.byKey(const Key('route_end_field')),
        'Vijayawada',
      );
      await _tapVisible(tester, find.byKey(const Key('save_route_button')));
      await tester.pumpAndSettle();

      expect(
        find.text('The route code has already been taken.'),
        findsOneWidget,
      );
      expect(find.text('Create New Route'), findsOneWidget);
    });

    testWidgets('route form edits an existing route with PUT payload', (
      WidgetTester tester,
    ) async {
      final _RouteApi api = _RouteApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'route-token'),
      );

      await tester.pumpWidget(
        _wrap(AdminRouteListScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();

      await _tapVisible(
        tester,
        find.byKey(const ValueKey<String>('edit_route_1')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Update Route Details'), findsOneWidget);
      expect(_fieldText(tester, 'route_name_field'), 'Hyderabad to Vijayawada');
      expect(_fieldText(tester, 'route_code_field'), 'RT-HYD-VJA');
      expect(_fieldText(tester, 'route_start_field'), 'Hyderabad');
      expect(_fieldText(tester, 'route_end_field'), 'Vijayawada');
      expect(_fieldText(tester, 'route_description_field'), 'Express route');
      expect(_fieldText(tester, 'route_duration_field'), '180');

      await tester.enterText(
        find.byKey(const Key('route_name_field')),
        'Hyderabad to Vijayawada Superfast',
      );
      await tester.enterText(
        find.byKey(const Key('route_description_field')),
        '',
      );
      await tester.enterText(
        find.byKey(const Key('route_duration_field')),
        '210',
      );
      await _tapVisible(tester, find.byKey(const Key('save_route_button')));
      await tester.pumpAndSettle();

      expect(
        find.text('Route RT-HYD-VJA updated successfully.'),
        findsOneWidget,
      );
      expect(find.text('Hyderabad to Vijayawada Superfast'), findsOneWidget);

      final http.Request put = harness.requests.firstWhere(
        (http.Request r) => r.method == 'PUT',
      );
      expect(put.url.path, '/api/v1/admin/routes/1');
      expect(jsonDecode(put.body), <String, dynamic>{
        'route_name': 'Hyderabad to Vijayawada Superfast',
        'route_code': 'RT-HYD-VJA',
        'start_location': 'Hyderabad',
        'end_location': 'Vijayawada',
        'description': null,
        'estimated_duration': 210,
      });
    });

    testWidgets('route list toggles status with confirmation and PATCH', (
      WidgetTester tester,
    ) async {
      final _RouteApi api = _RouteApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'route-token'),
      );

      await tester.pumpWidget(
        _wrap(AdminRouteListScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();

      await _tapVisible(
        tester,
        find.byKey(const ValueKey<String>('toggle_route_1')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Deactivate route?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(
        harness.requests.where((http.Request r) => r.method == 'PATCH'),
        isEmpty,
      );

      await _tapVisible(
        tester,
        find.byKey(const ValueKey<String>('toggle_route_1')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Deactivate'));
      await tester.pumpAndSettle();
      expect(
        find.text('Route RT-HYD-VJA deactivated successfully.'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('route_card_1')),
          matching: find.text('Inactive'),
        ),
        findsOneWidget,
      );

      await _tapVisible(
        tester,
        find.byKey(const ValueKey<String>('toggle_route_1')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Route RT-HYD-VJA activated successfully.'),
        findsOneWidget,
      );

      final List<http.Request> patches = harness.requests
          .where((http.Request r) => r.method == 'PATCH')
          .toList();
      expect(patches, hasLength(2));
      expect(patches.first.url.path, '/api/v1/admin/routes/1/status');
      expect(jsonDecode(patches.first.body), <String, dynamic>{
        'status': 'Inactive',
      });
      expect(jsonDecode(patches.last.body), <String, dynamic>{
        'status': 'Active',
      });
    });

    testWidgets('route details screen shows overview and ordered stops', (
      WidgetTester tester,
    ) async {
      final _RouteApi api = _RouteApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'route-token'),
      );

      await tester.pumpWidget(
        _wrap(AdminRouteListScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();

      await _tapVisible(
        tester,
        find.byKey(const ValueKey<String>('view_route_1')),
      );

      expect(find.text('Route Details'), findsOneWidget);
      expect(find.text('Route Overview'), findsOneWidget);
      expect(find.text('Hyderabad to Vijayawada'), findsOneWidget);
      expect(find.text('Express route'), findsOneWidget);
      expect(find.text('180 minutes'), findsOneWidget);
      expect(find.text('Ordered Stops'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('route_details_stop_1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('route_details_stop_2')),
        findsOneWidget,
      );
      expect(find.text('Pickup only'), findsOneWidget);
      expect(find.text('Pickup & drop'), findsOneWidget);

      await _tapVisible(
        tester,
        find.byKey(const Key('route_details_manage_stops_button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Manage Stops'), findsOneWidget);
      expect(find.text('Route Stops'), findsOneWidget);
    });

    testWidgets('route list 401 clears token and redirects to login', (
      WidgetTester tester,
    ) async {
      final _FakeStorage storage = _FakeStorage(token: 'expired-token');
      final _AuthHarness harness = _AuthHarness(
        (http.Request request) async =>
            _jsonResponse(_error('Unauthenticated.', 401), status: 401),
        storage: storage,
      );

      await tester.pumpWidget(
        _wrap(AdminRouteListScreen(authService: harness.authService)),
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

  group('Stop management screens', () {
    testWidgets('stop list shows sequence, details and pickup/drop badges', (
      WidgetTester tester,
    ) async {
      final _RouteApi api = _RouteApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'route-token'),
      );

      await tester.pumpWidget(
        _wrap(
          StopManagementScreen(
            authService: harness.authService,
            route: api.routeModel(1),
          ),
        ),
      );
      expect(find.text('Loading stops...'), findsOneWidget);
      await tester.pumpAndSettle();

      expect(find.text('Manage Stops'), findsOneWidget);
      expect(find.text('Route Stops'), findsOneWidget);
      expect(find.text('Hyderabad to Vijayawada'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('stop_card_1')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('stop_card_2')), findsOneWidget);
      expect(find.text('Miyapur'), findsOneWidget);
      expect(find.text('Miyapur Road, Hyderabad'), findsOneWidget);
      expect(find.text('Suryapet'), findsOneWidget);
      expect(find.text('Start 1'), findsNothing);
      expect(find.text('Stop 1'), findsOneWidget);
      expect(find.text('Stop 2'), findsOneWidget);

      final Finder card1 = find.byKey(const ValueKey<String>('stop_card_1'));
      expect(
        find.descendant(of: card1, matching: find.text('Pickup')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card1, matching: find.text('Drop')),
        findsOneWidget,
      );

      final IconButton upFirst = tester.widget<IconButton>(
        find.byKey(const ValueKey<String>('move_stop_up_1')),
      );
      final IconButton downLast = tester.widget<IconButton>(
        find.byKey(const ValueKey<String>('move_stop_down_2')),
      );
      expect(upFirst.onPressed, isNull);
      expect(downLast.onPressed, isNull);
    });

    testWidgets(
      'empty route shows empty state and add form defaults to order 1',
      (WidgetTester tester) async {
        final _RouteApi api = _RouteApi.seeded();
        final _AuthHarness harness = _AuthHarness(
          api.handle,
          storage: _FakeStorage(token: 'route-token'),
        );

        await tester.pumpWidget(
          _wrap(
            StopManagementScreen(
              authService: harness.authService,
              route: api.routeModel(3),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'No stops have been added to this route yet. Add the first stop to define the route sequence.',
          ),
          findsOneWidget,
        );
        await _tapVisible(
          tester,
          find.byKey(const Key('add_first_stop_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Add Stop to Route'), findsOneWidget);
        expect(_fieldText(tester, 'stop_order_field'), '1');
      },
    );

    testWidgets('add stop validates server errors and creates a new stop', (
      WidgetTester tester,
    ) async {
      final _RouteApi api = _RouteApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'route-token'),
      );

      await tester.pumpWidget(
        _wrap(
          StopManagementScreen(
            authService: harness.authService,
            route: api.routeModel(1),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _tapVisible(tester, find.byKey(const Key('add_stop_button')));
      await tester.pumpAndSettle();
      expect(find.text('Add Stop to Route'), findsOneWidget);
      expect(_fieldText(tester, 'stop_order_field'), '3');

      await tester.enterText(
        find.byKey(const Key('stop_name_field')),
        'miyapur',
      );
      await tester.enterText(
        find.byKey(const Key('stop_address_field')),
        'Duplicate address',
      );
      await _tapVisible(tester, find.byKey(const Key('save_stop_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('A stop with this name is already added to this route.'),
        findsOneWidget,
      );
      expect(find.text('Add Stop to Route'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('stop_name_field')), 'Kodad');
      await tester.enterText(
        find.byKey(const Key('stop_address_field')),
        'Bus Stand, Kodad',
      );
      await tester.enterText(find.byKey(const Key('stop_order_field')), '7');
      await _tapVisible(tester, find.byKey(const Key('save_stop_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('Stop order must be the next sequential position (3).'),
        findsOneWidget,
      );

      await tester.enterText(find.byKey(const Key('stop_order_field')), '3');
      await _tapVisible(tester, find.byKey(const Key('stop_pickup_switch')));
      await _tapVisible(tester, find.byKey(const Key('save_stop_button')));
      await tester.pumpAndSettle();

      expect(find.text('Manage Stops'), findsOneWidget);
      expect(find.text('Stop "Kodad" added successfully.'), findsOneWidget);
      expect(find.text('Kodad'), findsOneWidget);
      expect(find.text('Stop 3'), findsOneWidget);

      final http.Request post = harness.requests
          .where((http.Request r) => r.method == 'POST')
          .last;
      expect(post.url.path, '/api/v1/admin/routes/1/stops');
      expect(jsonDecode(post.body), <String, dynamic>{
        'stop_name': 'Kodad',
        'address': 'Bus Stand, Kodad',
        'stop_order': 3,
        'is_pickup_point': false,
        'is_drop_point': true,
      });
      final Map<String, dynamic> stored = api.findStop(1, 4);
      expect(stored['is_pickup_point'], isFalse);
      expect(stored['is_drop_point'], isTrue);
    });

    testWidgets('edit stop updates details, order and pickup/drop flags', (
      WidgetTester tester,
    ) async {
      final _RouteApi api = _RouteApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'route-token'),
      );

      await tester.pumpWidget(
        _wrap(
          StopManagementScreen(
            authService: harness.authService,
            route: api.routeModel(1),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _tapVisible(
        tester,
        find.byKey(const ValueKey<String>('edit_stop_1')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Update Stop Details'), findsOneWidget);
      expect(_fieldText(tester, 'stop_name_field'), 'Miyapur');
      expect(
        _fieldText(tester, 'stop_address_field'),
        'Miyapur Road, Hyderabad',
      );
      expect(_fieldText(tester, 'stop_order_field'), '1');

      await tester.enterText(
        find.byKey(const Key('stop_name_field')),
        'Miyapur Metro',
      );
      await tester.enterText(find.byKey(const Key('stop_order_field')), '2');
      await _tapVisible(tester, find.byKey(const Key('stop_drop_switch')));
      await _tapVisible(tester, find.byKey(const Key('save_stop_button')));
      await tester.pumpAndSettle();

      expect(
        find.text('Stop "Miyapur Metro" updated successfully.'),
        findsOneWidget,
      );

      final http.Request put = harness.requests.firstWhere(
        (http.Request r) => r.method == 'PUT',
      );
      expect(put.url.path, '/api/v1/admin/routes/1/stops/1');
      expect(jsonDecode(put.body), <String, dynamic>{
        'stop_name': 'Miyapur Metro',
        'address': 'Miyapur Road, Hyderabad',
        'stop_order': 2,
        'is_pickup_point': true,
        'is_drop_point': true,
      });
      expect(api.findStop(1, 2)['stop_order'], 1);
      expect(api.findStop(1, 1)['stop_order'], 2);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey<String>('stop_card_2'))).dy,
        lessThan(
          tester
              .getTopLeft(find.byKey(const ValueKey<String>('stop_card_1')))
              .dy,
        ),
      );
    });

    testWidgets('stop list reorders via move up and move down buttons', (
      WidgetTester tester,
    ) async {
      final _RouteApi api = _RouteApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'route-token'),
      );

      await tester.pumpWidget(
        _wrap(
          StopManagementScreen(
            authService: harness.authService,
            route: api.routeModel(1),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _tapVisible(
        tester,
        find.byKey(const ValueKey<String>('move_stop_down_1')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Stop order updated successfully.'), findsOneWidget);
      expect(api.findStop(1, 2)['stop_order'], 1);
      expect(api.findStop(1, 1)['stop_order'], 2);

      await _tapVisible(
        tester,
        find.byKey(const ValueKey<String>('move_stop_up_1')),
      );
      await tester.pumpAndSettle();
      expect(api.findStop(1, 1)['stop_order'], 1);
      expect(api.findStop(1, 2)['stop_order'], 2);

      final List<http.Request> puts = harness.requests
          .where((http.Request r) => r.method == 'PUT')
          .toList();
      expect(puts, hasLength(2));
      expect(puts.first.url.path, '/api/v1/admin/routes/1/stops/1');
      expect(jsonDecode(puts.first.body), <String, dynamic>{'stop_order': 2});
      expect(puts.last.url.path, '/api/v1/admin/routes/1/stops/1');
      expect(jsonDecode(puts.last.body), <String, dynamic>{'stop_order': 1});
    });

    testWidgets(
      'remove stop handles confirmation, 409 conflict and resequencing',
      (WidgetTester tester) async {
        final _RouteApi api = _RouteApi.seeded()..blockedStops.add('1:1');
        final _AuthHarness harness = _AuthHarness(
          api.handle,
          storage: _FakeStorage(token: 'route-token'),
        );

        await tester.pumpWidget(
          _wrap(
            StopManagementScreen(
              authService: harness.authService,
              route: api.routeModel(1),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await _tapVisible(
          tester,
          find.byKey(const ValueKey<String>('remove_stop_1')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Remove stop from route?'), findsOneWidget);
        await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
        await tester.pumpAndSettle();
        expect(
          harness.requests.where((http.Request r) => r.method == 'DELETE'),
          isEmpty,
        );

        await _tapVisible(
          tester,
          find.byKey(const ValueKey<String>('remove_stop_1')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Stop cannot be removed because it is referenced by existing bookings or boarding records on this route. Mark it as unavailable for pickup and drop instead.',
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('stop_card_1')),
          findsOneWidget,
        );

        api.blockedStops.remove('1:1');
        await _tapVisible(
          tester,
          find.byKey(const ValueKey<String>('remove_stop_1')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
        await tester.pumpAndSettle();

        expect(
          find.text('Stop "Miyapur" removed from this route.'),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey<String>('stop_card_1')), findsNothing);
        expect(api.routeStops(1).single['stop_name'], 'Suryapet');
        expect(api.routeStops(1).single['stop_order'], 1);
        expect(find.text('Stop 1'), findsOneWidget);
      },
    );

    testWidgets('stop form validates required fields and handles 401', (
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
          StopFormScreen(
            authService: harness.authService,
            routeId: 1,
            nextOrder: 1,
            totalStops: 0,
          ),
        ),
      );
      await _tapVisible(tester, find.byKey(const Key('save_stop_button')));
      await tester.pumpAndSettle();
      expect(find.text('Stop name is required.'), findsOneWidget);
      expect(find.text('Address is required.'), findsOneWidget);
      expect(harness.requests, isEmpty);

      await tester.enterText(
        find.byKey(const Key('stop_name_field')),
        'Miyapur',
      );
      await tester.enterText(
        find.byKey(const Key('stop_address_field')),
        'Miyapur Road',
      );
      await tester.enterText(find.byKey(const Key('stop_order_field')), '0');
      await _tapVisible(tester, find.byKey(const Key('save_stop_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('Stop order must be a whole number of at least 1.'),
        findsOneWidget,
      );
      expect(harness.requests, isEmpty);

      await tester.enterText(find.byKey(const Key('stop_order_field')), '1');
      await _tapVisible(tester, find.byKey(const Key('save_stop_button')));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(storage.token, isNull);
    });
  });

  group('Employee route list screen', () {
    testWidgets('shows only active routes with ordered stops and flags', (
      WidgetTester tester,
    ) async {
      final _RouteApi api = _RouteApi.seeded()
        ..includeInactiveForEmployee = true;
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'employee-token'),
      );

      await tester.pumpWidget(
        _wrap(EmployeeRouteListScreen(authService: harness.authService)),
      );
      expect(find.text('Loading routes...'), findsOneWidget);
      await tester.pumpAndSettle();

      expect(find.text('Available Routes'), findsOneWidget);
      expect(find.text('Active Routes'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('employee_route_card_1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('employee_route_card_3')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('employee_route_card_2')),
        findsNothing,
      );
      expect(find.text('Vijayawada to Guntur'), findsNothing);

      final Finder stop1 = find.byKey(
        const ValueKey<String>('employee_stop_1_1'),
      );
      final Finder stop2 = find.byKey(
        const ValueKey<String>('employee_stop_1_2'),
      );
      expect(stop1, findsOneWidget);
      expect(stop2, findsOneWidget);
      expect(
        tester.getTopLeft(stop1).dy,
        lessThan(tester.getTopLeft(stop2).dy),
      );

      expect(
        find.descendant(of: stop1, matching: find.text('Pickup')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: stop1, matching: find.text('Drop')),
        findsNothing,
      );
      expect(
        find.descendant(of: stop2, matching: find.text('Pickup')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: stop2, matching: find.text('Drop')),
        findsOneWidget,
      );

      expect(
        find.text('No stops are listed for this route yet.'),
        findsOneWidget,
      );
      final http.Request request = harness.requests.single;
      expect(request.method, 'GET');
      expect(request.url.path, '/api/v1/employee/routes');
      expect(request.headers['Authorization'], 'Bearer employee-token');
    });

    testWidgets('employee route list handles empty and error states', (
      WidgetTester tester,
    ) async {
      bool fail = true;
      final _RouteApi api = _RouteApi.seeded()..routes.clear();
      final _AuthHarness harness = _AuthHarness((http.Request request) async {
        if (fail) {
          fail = false;
          return _jsonResponse(_error('Temporary failure', 500), status: 500);
        }
        return api.handle(request);
      }, storage: _FakeStorage(token: 'employee-token'));

      await tester.pumpWidget(
        _wrap(EmployeeRouteListScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('The server encountered an error. Please try again later.'),
        findsOneWidget,
      );

      await _tapVisible(tester, find.text('Retry'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'No active routes are available right now. Please check back later.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('employee route list 401 clears token and redirects to login', (
      WidgetTester tester,
    ) async {
      final _FakeStorage storage = _FakeStorage(token: 'expired-token');
      final _AuthHarness harness = _AuthHarness(
        (http.Request request) async =>
            _jsonResponse(_error('Unauthenticated.', 401), status: 401),
        storage: storage,
      );

      await tester.pumpWidget(
        _wrap(EmployeeRouteListScreen(authService: harness.authService)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(storage.token, isNull);
    });
  });

  group('Dashboard integration', () {
    testWidgets('admin dashboard opens route management', (
      WidgetTester tester,
    ) async {
      final _RouteApi api = _RouteApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'route-token'),
      );

      await tester.pumpWidget(
        _wrap(
          AdminDashboardScreen(
            user: _userFrom(
              roleNames: const <String>['Admin'],
              name: 'Route Admin',
            ),
            authService: harness.authService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Fleet Management'), findsOneWidget);
      expect(find.byKey(const Key('admin_routes_tile')), findsOneWidget);
      await _tapVisible(tester, find.byKey(const Key('admin_routes_tile')));
      await tester.pumpAndSettle();

      expect(find.text('Route Management'), findsOneWidget);
      expect(find.text('Hyderabad to Vijayawada'), findsOneWidget);
    });

    testWidgets('employee dashboard opens available routes', (
      WidgetTester tester,
    ) async {
      final _RouteApi api = _RouteApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'employee-token'),
      );

      await tester.pumpWidget(
        _wrap(
          HomeScreen(
            user: _userFrom(name: 'Route Employee'),
            authService: harness.authService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('employee_routes_card')), findsOneWidget);
      await _tapVisible(tester, find.byKey(const Key('employee_routes_card')));
      await tester.pumpAndSettle();

      expect(find.text('Available Routes'), findsOneWidget);
      expect(find.text('Active Routes'), findsOneWidget);
      expect(find.text('Hyderabad to Vijayawada'), findsOneWidget);
      expect(find.text('Vijayawada to Guntur'), findsNothing);
    });
  });

  group('Route and stop screens narrow layout', () {
    testWidgets('new route and stop screens avoid overflow at 320px', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final _RouteApi api = _RouteApi.seeded();
      final _AuthHarness harness = _AuthHarness(
        api.handle,
        storage: _FakeStorage(token: 'route-token'),
      );

      final List<Widget> screens = <Widget>[
        AdminRouteListScreen(authService: harness.authService),
        RouteFormScreen(authService: harness.authService),
        RouteFormScreen(
          authService: harness.authService,
          route: api.routeModel(1),
        ),
        RouteDetailsScreen(authService: harness.authService, routeId: 1),
        StopManagementScreen(
          authService: harness.authService,
          route: api.routeModel(1),
        ),
        StopFormScreen(
          authService: harness.authService,
          routeId: 1,
          nextOrder: 3,
          totalStops: 2,
        ),
        EmployeeRouteListScreen(authService: harness.authService),
      ];

      for (final Widget screen in screens) {
        await tester.pumpWidget(_wrap(screen));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow or error on ${screen.runtimeType}',
        );
      }
    });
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
    final double target =
        (scrollable.position.pixels + rect.center.dy - viewSize.height / 2)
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

String _fieldText(WidgetTester tester, String key) {
  final Finder field = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(TextFormField),
  );
  return tester.widget<TextFormField>(field).controller!.text;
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

Map<String, dynamic> _userJson({
  int id = 1,
  String name = 'Test Employee',
  String email = 'test.employee@example.test',
  List<String> roleNames = const <String>['Employee'],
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

User _userFrom({
  String name = 'Test Employee',
  List<String> roleNames = const <String>['Employee'],
}) {
  return User.fromJson(_userJson(name: name, roleNames: roleNames));
}

Map<String, dynamic> _stopJson({
  required int id,
  required String stopName,
  required String address,
  required int stopOrder,
  required bool isPickup,
  required bool isDrop,
  String? arrivalTime,
  String status = 'Active',
}) {
  return <String, dynamic>{
    'id': id,
    'route_stop_id': id,
    'stop_id': id,
    'stop_name': stopName,
    'address': address,
    'stop_order': stopOrder,
    'arrival_time': arrivalTime,
    'is_pickup_point': isPickup,
    'is_drop_point': isDrop,
    'status': status,
  };
}

Map<String, dynamic> _adminRouteJson({
  int id = 1,
  String routeName = 'Hyderabad to Vijayawada',
  String routeCode = 'RT-HYD-VJA',
  String startLocation = 'Hyderabad',
  String endLocation = 'Vijayawada',
  String? description = 'Express route',
  int? estimatedDuration = 180,
  String status = 'Active',
  int tripsCount = 2,
  List<Map<String, dynamic>>? stops,
}) {
  return <String, dynamic>{
    'id': id,
    'route_name': routeName,
    'route_code': routeCode,
    'start_location': startLocation,
    'end_location': endLocation,
    'description': description,
    'estimated_duration': estimatedDuration,
    'status': status,
    'stops_count': stops?.length ?? 0,
    'trips_count': tripsCount,
    'stops': stops ?? const <Map<String, dynamic>>[],
  };
}

extension on BusRoute {
  Map<String, dynamic> toTestJson() {
    return <String, dynamic>{
      'id': id,
      'route_name': routeName,
      'route_code': routeCode,
      'start_location': startLocation,
      'end_location': endLocation,
      'description': description,
      'estimated_duration': estimatedDuration,
      'status': status,
      'stops': stops
          .map(
            (RouteStop stop) => <String, dynamic>{
              'id': stop.id,
              'stop_id': stop.stopId,
              'stop_name': stop.stopName,
              'address': stop.address,
              'stop_order': stop.stopOrder,
              'is_pickup_point': stop.isPickupPoint,
              'is_drop_point': stop.isDropPoint,
            },
          )
          .toList(),
    };
  }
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

/// In-memory test double mirroring the Day 13 Laravel route and stop APIs.
class _RouteApi {
  _RouteApi({List<Map<String, dynamic>>? routes})
    : routes = routes ?? <Map<String, dynamic>>[] {
    int maxRouteId = 0;
    int maxStopId = 0;
    for (final Map<String, dynamic> route in this.routes) {
      if ((route['id'] as int) > maxRouteId) maxRouteId = route['id'] as int;
      for (final dynamic stop in route['stops'] as List<dynamic>) {
        final Map<String, dynamic> stopMap = stop as Map<String, dynamic>;
        if ((stopMap['id'] as int) > maxStopId) {
          maxStopId = stopMap['id'] as int;
        }
      }
    }
    _nextRouteId = maxRouteId + 1;
    _nextStopId = maxStopId + 1;
    _nextRouteStopId = maxStopId + 1;
  }

  factory _RouteApi.seeded() {
    return _RouteApi(
      routes: <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'route_name': 'Hyderabad to Vijayawada',
          'route_code': 'RT-HYD-VJA',
          'start_location': 'Hyderabad',
          'end_location': 'Vijayawada',
          'description': 'Express route',
          'estimated_duration': 180,
          'status': 'Active',
          'trips_count': 2,
          'stops': <Map<String, dynamic>>[
            _stopJson(
              id: 1,
              stopName: 'Miyapur',
              address: 'Miyapur Road, Hyderabad',
              stopOrder: 1,
              isPickup: true,
              isDrop: false,
              arrivalTime: '07:30',
            ),
            _stopJson(
              id: 2,
              stopName: 'Suryapet',
              address: 'Highway Plaza, Suryapet',
              stopOrder: 2,
              isPickup: true,
              isDrop: true,
              arrivalTime: '10:15',
            ),
          ],
        },
        <String, dynamic>{
          'id': 2,
          'route_name': 'Vijayawada to Guntur',
          'route_code': 'RT-VJA-GNT',
          'start_location': 'Vijayawada',
          'end_location': 'Guntur',
          'description': null,
          'estimated_duration': 90,
          'status': 'Inactive',
          'trips_count': 0,
          'stops': <Map<String, dynamic>>[
            _stopJson(
              id: 3,
              stopName: 'Benz Circle',
              address: 'Benz Circle, Vijayawada',
              stopOrder: 1,
              isPickup: true,
              isDrop: true,
            ),
          ],
        },
        <String, dynamic>{
          'id': 3,
          'route_name': 'Guntur to Tenali',
          'route_code': 'RT-GNT-TNL',
          'start_location': 'Guntur',
          'end_location': 'Tenali',
          'description': null,
          'estimated_duration': null,
          'status': 'Active',
          'trips_count': 0,
          'stops': <Map<String, dynamic>>[],
        },
      ],
    );
  }

  final List<Map<String, dynamic>> routes;
  final Set<String> blockedStops = <String>{};
  bool includeInactiveForEmployee = false;
  late int _nextRouteId;
  late int _nextStopId;
  late int _nextRouteStopId;

  Map<String, dynamic>? _findRoute(int id) {
    for (final Map<String, dynamic> route in routes) {
      if (route['id'] == id) return route;
    }
    return null;
  }

  List<Map<String, dynamic>> routeStops(int routeId) {
    final Map<String, dynamic>? route = _findRoute(routeId);
    if (route == null) return <Map<String, dynamic>>[];
    final List<Map<String, dynamic>> stops =
        List<Map<String, dynamic>>.from(
          (route['stops'] as List<dynamic>).cast<Map<String, dynamic>>(),
        )..sort((Map<String, dynamic> a, Map<String, dynamic> b) {
          return (a['stop_order'] as int).compareTo(b['stop_order'] as int);
        });
    return stops;
  }

  Map<String, dynamic> findStop(int routeId, int stopId) {
    return routeStops(
      routeId,
    ).firstWhere((Map<String, dynamic> stop) => stop['id'] == stopId);
  }

  BusRoute routeModel(int id) {
    final Map<String, dynamic>? route = _findRoute(id);
    if (route == null) throw StateError('Route $id not found');
    return BusRoute.fromJson(_adminRoute(route));
  }

  Map<String, dynamic> _adminRoute(Map<String, dynamic> route) {
    final List<Map<String, dynamic>> stops = routeStops(route['id'] as int);
    return <String, dynamic>{
      ...route,
      'stops_count': stops.length,
      'trips_count': route['trips_count'] ?? 0,
      'stops': stops.map(Map<String, dynamic>.from).toList(),
    };
  }

  Map<String, dynamic> _employeeRoute(Map<String, dynamic> route) {
    return <String, dynamic>{
      'id': route['id'],
      'route_name': route['route_name'],
      'route_code': route['route_code'],
      'start_location': route['start_location'],
      'end_location': route['end_location'],
      'description': route['description'],
      'status': (route['status'] as String).toLowerCase(),
      'stops': routeStops(route['id'] as int)
          .map(
            (Map<String, dynamic> stop) => <String, dynamic>{
              'id': stop['id'],
              'stop_id': stop['stop_id'],
              'stop_name': stop['stop_name'],
              'address': stop['address'],
              'stop_order': stop['stop_order'],
              'is_pickup_point': stop['is_pickup_point'],
              'is_drop_point': stop['is_drop_point'],
            },
          )
          .toList(),
    };
  }

  Future<http.Response> _reply(
    Map<String, dynamic> body, {
    int status = 200,
  }) async {
    return http.Response(
      jsonEncode(body),
      status,
      headers: <String, String>{'content-type': 'application/json'},
    );
  }

  int _nextOrder(Map<String, dynamic> route) {
    final List<Map<String, dynamic>> stops = routeStops(route['id'] as int);
    if (stops.isEmpty) return 1;
    return stops
            .map((Map<String, dynamic> stop) => stop['stop_order'] as int)
            .reduce((int a, int b) => a > b ? a : b) +
        1;
  }

  void _resequence(Map<String, dynamic> route) {
    final List<Map<String, dynamic>> stops =
        List<Map<String, dynamic>>.from(
          (route['stops'] as List<dynamic>).cast<Map<String, dynamic>>(),
        )..sort((Map<String, dynamic> a, Map<String, dynamic> b) {
          return (a['stop_order'] as int).compareTo(b['stop_order'] as int);
        });
    for (int index = 0; index < stops.length; index++) {
      stops[index]['stop_order'] = index + 1;
    }
    route['stops'] = stops;
  }

  Future<http.Response> handle(http.Request request) async {
    final String path = request.url.path.replaceFirst('/api/v1', '');
    final String method = request.method;
    final Map<String, dynamic> body = request.body.trim().isEmpty
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(
            jsonDecode(request.body) as Map<String, dynamic>,
          );

    if (path == '/admin/dashboard' && method == 'GET') {
      return _reply(
        _success(<String, dynamic>{
          'user': _userJson(name: 'Route Admin', roleNames: <String>['Admin']),
          'counts': <String, dynamic>{
            'employees': 10,
            'drivers': 2,
            'buses': 5,
            'trips': 7,
          },
        }),
      );
    }
    if (path == '/employee/dashboard' && method == 'GET') {
      return _reply(
        _success(<String, dynamic>{
          'user': _userJson(name: 'Route Employee'),
          'employee': <String, dynamic>{
            'id': 1,
            'employee_code': 'EMP-013',
            'department': 'Engineering',
            'designation': 'Software Engineer',
            'office_location': 'Hyderabad',
            'joining_date': '2025-01-15',
          },
          'scheduled_trips_count': 1,
        }),
      );
    }
    if (path == '/employee/routes' && method == 'GET') {
      final List<Map<String, dynamic>> active = routes
          .where(
            (Map<String, dynamic> route) =>
                includeInactiveForEmployee ||
                (route['status'] as String).toLowerCase() == 'active',
          )
          .map(_employeeRoute)
          .toList();
      return _reply(
        _success(active, message: 'Available routes fetched successfully'),
      );
    }
    if (path == '/admin/routes' && method == 'GET') {
      return _reply(
        _success(
          routes.map(_adminRoute).toList(),
          message: 'Routes retrieved successfully.',
        ),
      );
    }
    if (path == '/admin/routes' && method == 'POST') {
      final String name = '${body['route_name'] ?? ''}'.trim();
      final String code = '${body['route_code'] ?? ''}'.trim().toUpperCase();
      final Map<String, dynamic> errors = <String, dynamic>{};
      if (name.isEmpty) {
        errors['route_name'] = <String>['The route name field is required.'];
      }
      if (code.isEmpty) {
        errors['route_code'] = <String>['The route code field is required.'];
      } else if (routes.any(
        (Map<String, dynamic> route) =>
            (route['route_code'] as String).toUpperCase() == code,
      )) {
        errors['route_code'] = <String>[
          'The route code has already been taken.',
        ];
      }
      if ('${body['start_location'] ?? ''}'.trim().isEmpty) {
        errors['start_location'] = <String>[
          'The start location field is required.',
        ];
      }
      if ('${body['end_location'] ?? ''}'.trim().isEmpty) {
        errors['end_location'] = <String>[
          'The end location field is required.',
        ];
      }
      if (errors.isNotEmpty) {
        return _reply(
          _error('Validation failed.', 422, errors: errors),
          status: 422,
        );
      }
      final Map<String, dynamic> route = <String, dynamic>{
        'id': _nextRouteId++,
        'route_name': name,
        'route_code': code,
        'start_location': '${body['start_location']}'.trim(),
        'end_location': '${body['end_location']}'.trim(),
        'description': body['description'],
        'estimated_duration': body['estimated_duration'],
        'status': 'Active',
        'trips_count': 0,
        'stops': <Map<String, dynamic>>[],
      };
      routes.add(route);
      return _reply(
        _success(_adminRoute(route), message: 'Route created successfully.'),
        status: 201,
      );
    }

    final RegExpMatch? routeStatus = RegExp(
      r'^/admin/routes/(\d+)/status$',
    ).firstMatch(path);
    if (routeStatus != null && method == 'PATCH') {
      final int routeId = int.parse(routeStatus.group(1)!);
      final Map<String, dynamic>? route = _findRoute(routeId);
      if (route == null) {
        return _reply(_error('Route not found.', 404), status: 404);
      }
      final String status = '${body['status'] ?? ''}'.trim();
      if (status.toLowerCase() != 'active' &&
          status.toLowerCase() != 'inactive') {
        return _reply(
          _error(
            'Validation failed.',
            422,
            errors: <String, dynamic>{
              'status': <String>['The selected status is invalid.'],
            },
          ),
          status: 422,
        );
      }
      route['status'] = status.toLowerCase() == 'active'
          ? 'Active'
          : 'Inactive';
      return _reply(
        _success(
          _adminRoute(route),
          message: route['status'] == 'Active'
              ? 'Route activated successfully.'
              : 'Route deactivated successfully.',
        ),
      );
    }

    final RegExpMatch? stopsMatch = RegExp(
      r'^/admin/routes/(\d+)/stops$',
    ).firstMatch(path);
    if (stopsMatch != null) {
      final int routeId = int.parse(stopsMatch.group(1)!);
      final Map<String, dynamic>? route = _findRoute(routeId);
      if (route == null) {
        return _reply(_error('Route not found.', 404), status: 404);
      }
      if (method == 'GET') {
        return _reply(
          _success(
            routeStops(routeId),
            message: 'Route stops retrieved successfully.',
          ),
        );
      }
      if (method == 'POST') {
        final String name = '${body['stop_name'] ?? ''}'.trim();
        final String address = '${body['address'] ?? ''}'.trim();
        final Map<String, dynamic> errors = <String, dynamic>{};
        if (name.isEmpty) {
          errors['stop_name'] = <String>['The stop name field is required.'];
        }
        if (address.isEmpty) {
          errors['address'] = <String>['The address field is required.'];
        }
        if (errors.isNotEmpty) {
          return _reply(
            _error('Validation failed.', 422, errors: errors),
            status: 422,
          );
        }
        final List<Map<String, dynamic>> existing = routeStops(routeId);
        if (existing.any(
          (Map<String, dynamic> stop) =>
              (stop['stop_name'] as String).toLowerCase() == name.toLowerCase(),
        )) {
          return _reply(
            _error(
              'Validation failed.',
              422,
              errors: <String, dynamic>{
                'stop_name': <String>[
                  'A stop with this name is already added to this route.',
                ],
              },
            ),
            status: 422,
          );
        }
        final int nextOrder = _nextOrder(route);
        if (body['stop_order'] != null) {
          final int requested = (body['stop_order'] as num).toInt();
          if (existing.any(
            (Map<String, dynamic> stop) => stop['stop_order'] == requested,
          )) {
            return _reply(
              _error(
                'Validation failed.',
                422,
                errors: <String, dynamic>{
                  'stop_order': <String>[
                    'The stop order has already been taken on this route.',
                  ],
                },
              ),
              status: 422,
            );
          }
          if (requested != nextOrder) {
            return _reply(
              _error(
                'Validation failed.',
                422,
                errors: <String, dynamic>{
                  'stop_order': <String>[
                    'Stop order must be the next sequential position ($nextOrder).',
                  ],
                },
              ),
              status: 422,
            );
          }
        }
        final int stopId = _nextStopId++;
        final Map<String, dynamic> stop = _stopJson(
          id: stopId,
          stopName: name,
          address: address,
          stopOrder: nextOrder,
          isPickup: body['is_pickup_point'] is bool
              ? body['is_pickup_point'] as bool
              : true,
          isDrop: body['is_drop_point'] is bool
              ? body['is_drop_point'] as bool
              : true,
        );
        stop['route_stop_id'] = _nextRouteStopId++;
        (route['stops'] as List<dynamic>).add(stop);
        return _reply(
          _success(stop, message: 'Stop added to route successfully.'),
          status: 201,
        );
      }
    }

    final RegExpMatch? stopMatch = RegExp(
      r'^/admin/routes/(\d+)/stops/(\d+)$',
    ).firstMatch(path);
    if (stopMatch != null) {
      final int routeId = int.parse(stopMatch.group(1)!);
      final int stopId = int.parse(stopMatch.group(2)!);
      final Map<String, dynamic>? route = _findRoute(routeId);
      if (route == null) {
        return _reply(_error('Route not found.', 404), status: 404);
      }
      final List<Map<String, dynamic>> stops = routeStops(routeId);
      final int stopIndex = stops.indexWhere(
        (Map<String, dynamic> stop) => stop['stop_id'] == stopId,
      );
      if (stopIndex == -1) {
        return _reply(
          _error('Stop not found on this route.', 404),
          status: 404,
        );
      }
      final Map<String, dynamic> stop = stops[stopIndex];
      if (method == 'PUT') {
        if (body.containsKey('stop_name')) {
          final String name = '${body['stop_name']}'.trim();
          if (stops.any(
            (Map<String, dynamic> other) =>
                other['stop_id'] != stopId &&
                (other['stop_name'] as String).toLowerCase() ==
                    name.toLowerCase(),
          )) {
            return _reply(
              _error(
                'Validation failed.',
                422,
                errors: <String, dynamic>{
                  'stop_name': <String>[
                    'A stop with this name already exists on this route.',
                  ],
                },
              ),
              status: 422,
            );
          }
          stop['stop_name'] = name;
        }
        if (body.containsKey('address')) {
          stop['address'] = '${body['address']}'.trim();
        }
        if (body.containsKey('is_pickup_point')) {
          stop['is_pickup_point'] = body['is_pickup_point'] as bool;
        }
        if (body.containsKey('is_drop_point')) {
          stop['is_drop_point'] = body['is_drop_point'] as bool;
        }
        if (body.containsKey('stop_order')) {
          final int requested = (body['stop_order'] as num).toInt();
          if (requested < 1 || requested > stops.length) {
            return _reply(
              _error(
                'Validation failed.',
                422,
                errors: <String, dynamic>{
                  'stop_order': <String>[
                    'Stop order must be between 1 and ${stops.length}.',
                  ],
                },
              ),
              status: 422,
            );
          }
          final List<Map<String, dynamic>> ordered =
              List<Map<String, dynamic>>.from(stops)..removeWhere(
                (Map<String, dynamic> item) => item['stop_id'] == stopId,
              );
          ordered.insert(requested - 1, stop);
          for (int index = 0; index < ordered.length; index++) {
            ordered[index]['stop_order'] = index + 1;
          }
          route['stops'] = ordered;
        }
        final Map<String, dynamic> updated = routeStops(
          routeId,
        ).firstWhere((Map<String, dynamic> item) => item['stop_id'] == stopId);
        return _reply(_success(updated, message: 'Stop updated successfully.'));
      }
      if (method == 'DELETE') {
        if (blockedStops.contains('$routeId:$stopId')) {
          return _reply(
            _error(
              'Stop cannot be removed because it is referenced by existing bookings or boarding records on this route. Mark it as unavailable for pickup and drop instead.',
              409,
            ),
            status: 409,
          );
        }
        (route['stops'] as List<dynamic>).removeWhere(
          (dynamic item) => (item as Map<String, dynamic>)['stop_id'] == stopId,
        );
        _resequence(route);
        return _reply(
          _success(null, message: 'Stop removed from route successfully.'),
        );
      }
    }

    final RegExpMatch? routeMatch = RegExp(
      r'^/admin/routes/(\d+)$',
    ).firstMatch(path);
    if (routeMatch != null) {
      final int routeId = int.parse(routeMatch.group(1)!);
      final Map<String, dynamic>? route = _findRoute(routeId);
      if (route == null) {
        return _reply(_error('Route not found.', 404), status: 404);
      }
      if (method == 'GET') {
        return _reply(
          _success(
            _adminRoute(route),
            message: 'Route retrieved successfully.',
          ),
        );
      }
      if (method == 'PUT') {
        if (body.containsKey('route_code')) {
          final String code = '${body['route_code']}'.trim().toUpperCase();
          if (routes.any(
            (Map<String, dynamic> other) =>
                other['id'] != routeId &&
                (other['route_code'] as String).toUpperCase() == code,
          )) {
            return _reply(
              _error(
                'Validation failed.',
                422,
                errors: <String, dynamic>{
                  'route_code': <String>[
                    'The route code has already been taken.',
                  ],
                },
              ),
              status: 422,
            );
          }
          route['route_code'] = code;
        }
        for (final String field in <String>[
          'route_name',
          'start_location',
          'end_location',
          'description',
          'estimated_duration',
        ]) {
          if (body.containsKey(field)) {
            route[field] = body[field];
          }
        }
        return _reply(
          _success(_adminRoute(route), message: 'Route updated successfully.'),
        );
      }
    }

    return _reply(_error('Not found', 404), status: 404);
  }
}
