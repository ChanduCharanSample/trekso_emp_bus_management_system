# Day 13 Route and Stop Management Report

## 1. Objective and completion status

**Status: IMPLEMENTED AND AUTOMATED-TESTED** (Laravel API, additive migration, Flutter admin and employee screens, dashboard integration, automated tests and live local MySQL verification). Manual device/emulator UI walkthrough and screenshot capture remain as explicitly listed follow-up items in section 9; no screenshots have been captured for this report.

Day 13 adds administrator route management and ordered route-stop management on top of the existing Trekso Laravel backend and Flutter application. Existing trips, bookings, boarding records, routes, stops and Day 01-12 functionality are preserved.

Implemented functionality:

- Admin route list, create, details, update and status update APIs under `/api/v1/admin/routes`.
- Admin ordered stop list, add, update/reorder and remove APIs under `/api/v1/admin/routes/{id}/stops`.
- Employee active-route listing API at `/api/v1/employee/routes` (employee role only).
- Additive migration for route description and route-stop pickup/drop flags, duplicate membership protection and positive stop-order validation.
- Flutter admin route list, route create/edit form, route details, stop management, add/edit stop form and confirmation/error/empty/loading states.
- Flutter employee route list showing only active routes, ordered stops and pickup/drop availability.
- Admin dashboard Route Management tile and employee dashboard Available Routes card.
- Backend feature tests and Flutter model/service/widget tests.

## 2. Architecture audit and branch baseline

### Existing backend

- API responses use the existing `ApiResponse` envelope (`success`, `message`, `errors`, `data`) under `/api/v1`.
- Admin endpoints are protected by existing `auth:sanctum` + `role:admin`; employee routes use `auth:sanctum` + `role:employee`.
- Existing schema columns are reused: `routes.start_location` represents the starting point, `routes.end_location` represents the destination, and `stops.address` represents the stop location/address.
- Route-stop membership reuses the existing `route_stops` table. Deleting a stop from a route deletes only the route-stop mapping and preserves the master stop record.
- No existing table, column or record was dropped or reset. No trips, bookings or boarding records are deleted by any Day 13 endpoint.

### Existing Flutter app

- Authentication and API transport reuse `AuthService`, `ApiService`, `ApiConfig`, `ApiException` and `AuthStorageService`.
- New route/stop screens call the real API; no mock data is used in production code.
- Day 13 screens use a feature-local UI helper module (`lib/widgets/route_ui.dart`) plus existing tracked widgets (`CustomButton`, `CustomTextField`, `MessageBanner`, `DetailRow`, `SectionHeading`) so the feature has no dependency on unrelated uncommitted working-tree changes.

### Branch baseline

- Branch: `feature/day-13-route-stop-management`.
- The local and remote `develop` branches were stale at Day 07 when this work started. The branch was therefore created from the current Day 12 branch state (`d94656a`) with the existing uncommitted working tree preserved.
- Pre-existing uncommitted user work (including `dart_practices/*` deletions, modified UI files, untracked design-system widgets/assets, `.idea/` and the scratch probe test) was intentionally excluded from the Day 13 commits. Only Day 13 additions were staged in overlapping dashboard/home/form-widget files.

## 3. Database changes

Additive migration: `trekso_backend/database/migrations/2026_12_31_000001_add_day13_route_stop_management_fields.php`.

Changes:

- `routes.description`: nullable text column for optional route notes.
- `route_stops.is_pickup_point`: boolean, default true.
- `route_stops.is_drop_point`: boolean, default true.
- Unique index on `route_stops(route_id, stop_id)` to prevent duplicate stop membership on a route.
- MySQL check constraint `chk_route_stops_stop_order_positive` ensuring `route_stops.stop_order > 0`.
- Existing `route_stops` rows received default `true` pickup/drop flags during the additive migration.

Local MySQL verification after migration:

- Migration `2026_12_31_000001_add_day13_route_stop_management_fields` is recorded as ran (batch 3).
- Existing data preserved: 2 routes, 5 stops, 6 route-stops, 3 trips, 5 bookings, 3 boarding records.
- Unique indexes present: existing `(route_id, stop_order)` primary membership index and new `route_stops_route_id_stop_id_unique (route_id, stop_id)`.
- Check constraint present: `chk_route_stops_stop_order_positive` with clause `(stop_order > 0)`.
- Verified route columns include `start_location`, `end_location`, `description` and route-stop columns include `is_pickup_point`, `is_drop_point`.

## 4. Backend API implementation

### Routes and authorization

| Method | Endpoint | Handler | Middleware | Success |
|---|---|---|---|---|
| GET | `/api/v1/admin/routes` | `RouteController@index` | `auth:sanctum`, `role:admin` | 200 |
| POST | `/api/v1/admin/routes` | `RouteController@store` | `auth:sanctum`, `role:admin` | 201 |
| GET | `/api/v1/admin/routes/{id}` | `RouteController@show` | `auth:sanctum`, `role:admin` | 200 |
| PUT | `/api/v1/admin/routes/{id}` | `RouteController@update` | `auth:sanctum`, `role:admin` | 200 |
| PATCH | `/api/v1/admin/routes/{id}/status` | `RouteController@updateStatus` | `auth:sanctum`, `role:admin` | 200 |
| GET | `/api/v1/admin/routes/{id}/stops` | `RouteStopController@index` | `auth:sanctum`, `role:admin` | 200 |
| POST | `/api/v1/admin/routes/{id}/stops` | `RouteStopController@store` | `auth:sanctum`, `role:admin` | 201 |
| PUT | `/api/v1/admin/routes/{id}/stops/{stopId}` | `RouteStopController@update` | `auth:sanctum`, `role:admin` | 200 |
| DELETE | `/api/v1/admin/routes/{id}/stops/{stopId}` | `RouteStopController@destroy` | `auth:sanctum`, `role:admin` | 200 |
| GET | `/api/v1/employee/routes` | `EmployeeRouteController@index` | `auth:sanctum`, `role:employee` | 200 |

### Behavior and payloads

- Route fields: `route_name`, `route_code` (trimmed, stored uppercase, case-insensitive uniqueness), `start_location`, `end_location`, optional `description`, optional `estimated_duration` (positive integer minutes), and status `Active`/`Inactive`.
- Route responses include `stops_count`, `trips_count`, and ordered `stops` so list and detail screens can show real summaries without client-side aggregation.
- Route status updates accept `Active`/`Inactive` case-insensitively, normalize status, and never touch trips/bookings. Messages: `Route activated successfully.` / `Route deactivated successfully.`
- Stop add accepts either an existing `stop_id` or `stop_name` + `address`; existing stops are matched case-insensitively and reused rather than duplicated. Duplicate route membership and duplicate names return 422 validation errors.
- Stop updates support `stop_name`, `address`, `stop_order`, `arrival_time`, `is_pickup_point` and `is_drop_point`. Moving a stop to another order reorders remaining stops contiguously (1..N) using a positive temporary offset so the positive-order constraint is not violated mid-update.
- Stop removal deletes only the route-stop row and resequences the remaining stops. If the route stop is referenced by bookings or boarding records on trips for that route, the API returns 409 Conflict instead of deleting related data.
- Employee route responses include only active routes, ordered stops, pickup/drop flags and route metadata; inactive routes and admin-only metadata are excluded. Employee role access is enforced by middleware and tested.
- Shared payload shaping lives in `trekso_backend/app/Support/RoutePresenter.php`; models cast stop-order and pickup/drop flags in `app/Models/RouteStop.php`.

## 5. Flutter implementation

### Models and services

- `lib/models/bus_route.dart`: `BusRoute` and `RouteStop` parsing, sorting by stop order, active/status helpers, pickup/drop availability labels, validation and next-order calculation.
- `lib/core/api_config.dart`: admin/employee route and stop path constants/helpers.
- `lib/services/api_service.dart`: added `patch` request support.
- `lib/services/auth_service.dart`: fetch/create/update/status route methods, fetch/add/update/remove route-stop methods, and `fetchEmployeeRoutes`, using existing token/401/error handling.
- `lib/widgets/custom_text_field.dart` and `lib/widgets/custom_button.dart`: additive `maxLines`/`minLines` and optional `leadingIcon` support used by route/stop forms, kept backward compatible.

### Screens

- `admin_route_list_screen.dart`: route cards with status summaries, Add Route, Details, Manage Stops, Edit, Activate/Deactivate confirmation, retry/empty/error states and 401 redirect.
- `route_form_screen.dart`: create/edit fields for name, code, starting point, destination, description and duration; client validation mirrors API constraints; handles duplicate-code 422 errors.
- `route_details_screen.dart`: route overview, ordered stop badges and edit/manage/status actions.
- `stop_management_screen.dart`: ordered stop list with sequence, address, arrival time and pickup/drop badges; Add Stop, move up/down reordering, Edit and Remove; handles confirmation, 409 conflict message and reload/resequencing.
- `stop_form_screen.dart`: add/edit stop name, address, order and pickup/drop switches; defaults add order to next sequence; surfaces API validation errors.
- `employee_route_list_screen.dart`: active routes only with ordered stops and pickup/drop availability badges, empty/error/retry/401 handling.
- Dashboard integration: `admin_dashboard_screen.dart` adds the `admin_routes_tile` Route Management card; `home_screen.dart` adds the `employee_routes_card` Available Routes entry.

## 6. Automated verification (actual results)

### Backend

- `php artisan test`: **91 tests passed, 1135 assertions**.
- New feature suites:
  - `tests/Feature/Api/V1/RouteManagementTest.php` — covers admin auth/role enforcement, listing/detail, create validation, duplicate code conflict, update, status toggle, inactive routes, trip/bookings preservation and 404 cases.
  - `tests/Feature/Api/V1/RouteStopManagementTest.php` — covers stop list ordering, add existing/new stop, duplicate membership/name/order validation, update details/order/flags, reorder contiguity, remove/resequence, 409 conflict protection, 404 and auth/role cases.
  - `tests/Feature/Api/V1/EmployeeRouteApiTest.php` — covers employee-only access, active-only filtering, ordered stops/flags and excluded admin metadata.
- `php -l` passed for all new/changed PHP controller, presenter, model and migration files.
- `php artisan route:list --path=api/v1`: all 10 new Day 13 endpoints registered.
- `php artisan migrate:status`: Day 13 migration ran; no pending migrations.
- Live local MySQL integrity check after migration: existing row counts preserved and new unique/check constraints confirmed.

### Flutter

- `flutter test test/route_stop_management_test.dart`: **25 tests passed**.
  - Covers model parsing/helpers and validation, service paths/payloads/error mapping/401, admin route list/form/details/status toggle, stop list/add/edit/reorder/remove/conflict resequencing, employee route list, dashboard integration and 320px narrow layout for new screens.
- `flutter analyze lib`: **No issues found**.
- Existing targeted tests (`flutter test test/admin_fleet_test.dart test/widget_test.dart`): 77 passed, 2 failed. Both failures are pre-existing narrow-viewport `RenderFlex` overflows (37px in the preserved widget/narrow test and 8.5px in the fleet narrow test) caused by pre-existing uncommitted UI changes in unrelated screens; they are not caused by Day 13 screens. Full `flutter analyze` without a path also reports errors from the pre-existing untracked scratch test `test/_probe_narrow_test.dart`, which is not part of Day 13 and was not committed.

## 7. Manual screenshot checklist (not captured)

The following device/emulator or browser walkthrough screenshots are still required as manual evidence; none are claimed as captured here:

1. Admin dashboard showing Route Management tile.
2. Admin route list with real routes, statuses, stop counts and actions.
3. Admin route list empty state and Add Route form validation errors.
4. Route create success and duplicate route code error.
5. Route edit form populated with existing values and saved confirmation.
6. Route deactivate/activate confirmation dialog and updated status.
7. Route details screen with ordered stops and pickup/drop badges.
8. Stop management list with sequence, address, arrival time and pickup/drop labels.
9. Add stop form (existing/new stop, order, pickup/drop switches) and server validation error.
10. Stop edit/reorder result showing contiguous order.
11. Remove stop confirmation and 409 conflict message when referenced.
12. Employee dashboard Available Routes card.
13. Employee Available Routes list showing active routes only, ordered stops and pickup/drop flags.
14. Session-expired/401 redirect from a Day 13 screen.

## 8. Follow-up notes

- Manual UI walkthrough on a device/emulator with the running Laravel API is still pending.
- Pre-existing working-tree UI changes and the untracked probe test remain outside the Day 13 commits.
