# Day 12 Bus and Driver Management

## 1. Objective and completion status

**Status: COMPLETED** (implementation, automated tests, live MySQL HTTP verification, documentation). Manual device/emulator UI walkthrough and screenshot capture remain as explicitly listed follow-up items in sections 12 and 13.

Day 12 adds administrator bus management, driver management and driver-to-bus assignment on top of the existing Trekso Laravel backend and Flutter admin app. All Day 01-11 functionality was preserved; no new project, duplicate authentication system, duplicate core table or blind schema assumption was introduced.

Implemented functionality:

- Admin CRUD APIs for buses under `/api/v1/admin/buses`.
- Admin CRUD APIs for drivers under `/api/v1/admin/drivers`.
- Driver assignment and unassignment APIs under `/api/v1/admin/buses/{id}/assign-driver`.
- Additive `bus_driver_assignments` table with one active assignment per bus and one active bus per driver.
- Admin Flutter bus list/create/edit/deactivate/delete flow.
- Admin Flutter driver list/create/edit/deactivate/delete flow, including creating a new Driver user account or linking an existing user ID.
- Admin Flutter driver assignment screen with available-driver filtering, change driver, remove assignment, conflict and error states.
- Admin dashboard Fleet Management navigation tiles.
- Automated Laravel and Flutter tests plus live HTTP smoke test against local MySQL.

## 2. Architecture audit and approach

### Existing backend

- Laravel API versioning is `/api/v1`, with `ApiResponse` envelope (`success`, `message`, `errors`, `data`).
- Admin routes are protected by existing `auth:sanctum` and `role:admin` middleware in `routes/api.php`.
- Existing models and tables already included `buses`, `drivers`, `users`, `roles`, `user_roles`, `trips`, `routes`, `bookings`, etc.
- Before Day 12, buses and drivers were linked only indirectly through historical `trips`. There was no current-assignment table.
- Existing Day 08 public bus endpoints (`GET /api/v1/buses`, `GET /api/v1/buses/{id}`) were preserved unchanged.

### Existing Flutter app

- Authentication uses `AuthService`, `ApiService`, `AuthStorageService` and role-based navigation from `DashboardScreen`.
- Reusable widgets `CustomTextField`, `CustomButton`, `MessageBanner`, `SectionHeading`, `DetailRow` and the existing theme were reused.
- No hardcoded bus/driver records were added; all screens call the real API through `AuthService`/`ApiService`.

### Branch baseline

- Work was created on `feature/day-12-bus-driver-management` from `feature/day-11-employee-management` so Day 01-11 work is included.
- Pre-existing uncommitted working-tree changes (including unrelated `dart_practices/*` deletions, generated platform plugin line-ending-only changes, and untracked `.idea/`) were left untouched and excluded from the Day 12 commit.

## 3. Database changes

Additive migration: `trekso_backend/database/migrations/2026_12_30_000001_create_bus_driver_assignments_table.php`.

Table `bus_driver_assignments`:

| Column | Definition |
|---|---|
| `id` | unsigned/big integer primary key (auto increment) |
| `bus_id` | big integer, unique, FK -> `buses.id` |
| `driver_id` | big integer, unique, FK -> `drivers.id` |
| `assigned_at` | timestamp nullable, default current timestamp |

- Unique `bus_id`: at most one active driver per bus.
- Unique `driver_id`: at most one active bus per driver.
- No existing table or column was altered or dropped. Historical `trips` are never modified by assignment/unassignment.
- Model: `trekso_backend/app/Models/BusDriverAssignment.php` with `bus()` and `driver()` relations.
- Local MySQL migration applied successfully: 16 migrations ran, including `2026_12_30_000001_create_bus_driver_assignments_table` (batch 2).
- Verified live table columns: `id`, `bus_id`, `driver_id`, `assigned_at`.

## 4. Backend API implementation

### Routes and authorization

All new admin endpoints are inside the existing `auth:sanctum` + `role:admin` group. Non-admin roles receive `403 Forbidden.`; missing/invalid/revoked tokens receive `401 Unauthenticated.`. Client-supplied role values are never trusted.

| Method | Endpoint | Handler | Middleware | Success |
|---|---|---|---|---|
| GET | `/api/v1/admin/buses` | `BusController@adminIndex` | `auth:sanctum`, `role:admin` | 200 |
| GET | `/api/v1/admin/buses/{id}` | `BusController@adminShow` | `auth:sanctum`, `role:admin` | 200 |
| POST | `/api/v1/admin/buses` | `BusController@store` | `auth:sanctum`, `role:admin` | 201 |
| PUT | `/api/v1/admin/buses/{id}` | `BusController@update` | `auth:sanctum`, `role:admin` | 200 |
| DELETE | `/api/v1/admin/buses/{id}` | `BusController@destroy` | `auth:sanctum`, `role:admin` | 200 |
| POST | `/api/v1/admin/buses/{id}/assign-driver` | `BusController@assignDriver` | `auth:sanctum`, `role:admin` | 200 |
| DELETE | `/api/v1/admin/buses/{id}/assign-driver` | `BusController@unassignDriver` | `auth:sanctum`, `role:admin` | 200 |
| GET | `/api/v1/admin/drivers` | `DriverController@index` | `auth:sanctum`, `role:admin` | 200 |
| GET | `/api/v1/admin/drivers/{id}` | `DriverController@show` | `auth:sanctum`, `role:admin` | 200 |
| POST | `/api/v1/admin/drivers` | `DriverController@store` | `auth:sanctum`, `role:admin` | 201 |
| PUT | `/api/v1/admin/drivers/{id}` | `DriverController@update` | `auth:sanctum`, `role:admin` | 200 |
| DELETE | `/api/v1/admin/drivers/{id}` | `DriverController@destroy` | `auth:sanctum`, `role:admin` | 200 |

Route model IDs use `whereNumber('id')` so non-numeric IDs return 404 envelopes.

### Bus API behavior

- Admin bus payload: `id`, `bus_number`, `bus_name`, `capacity`, `bus_type`, `status`, `created_at`, `assigned_driver`.
- `assigned_driver` embeds safe driver summary + linked user summary (`id`, `name`, `email`, `phone`, `status` only, never password/token).
- `POST` validation: `bus_number` required string max 50 unique; `bus_name` nullable string max 100; `capacity` required integer min 1; `bus_type` nullable string max 50; `status` nullable in `Active`, `Maintenance`, `Inactive` (default `Active`).
- `PUT` accepts only `bus_number`, `bus_name`, `capacity`, `bus_type`, `status`; any other field is rejected with 422 `This field cannot be updated.`.
- Setting a bus to `Maintenance` or `Inactive` removes any current assignment and releases the driver from `Assigned` to `Available` when the driver was `Assigned`.
- `DELETE` returns 409 if the bus has associated trips or a current driver assignment; otherwise deletes and returns 200.
- `assign-driver` body: `driver_id` required existing driver.
  - Bus must exist (404) and be `Active` (409 otherwise).
  - Driver must exist (404), must be `Available` (409 otherwise), and must not already be assigned to any bus (409 otherwise).
  - Re-assigning the same driver to the same bus returns 409.
  - Assigning a new available driver to a bus that already has a different driver replaces the old assignment, releases the previous driver to `Available`, assigns the new driver, and sets the new driver to `Assigned`.
- `unassign-driver` removes the current assignment, releases driver `Assigned` -> `Available`, returns updated bus; 404 if no assignment exists.

### Driver API behavior

- Driver payload: `id`, `user_id`, `driver_code`, `license_number`, `license_expiry` (`Y-m-d` or null), `experience_years`, `availability_status`, `created_at`, `user` (safe summary), `assigned_bus` (compact bus summary or null).
- `POST` supports two modes:
  1. Link existing user: `user_id` required existing user, unique in `drivers`.
  2. Create new user account transactionally: `name`, `email`, `password` required; `phone`, `status` optional. Creates user with hashed password and attaches existing `Driver` role if the role exists.
  - Driver fields: `driver_code` required unique max 50; `license_number` required max 100; `license_expiry` nullable date `Y-m-d`; `experience_years` nullable integer 0-60; `availability_status` nullable in manual statuses `Available`, `On Trip`, `Leave`, `Inactive` (default `Available`).
- `PUT` accepts only `driver_code`, `license_number`, `license_expiry`, `experience_years`, `availability_status`; other fields (including user email/name/status/roles) are rejected with 422.
- `Assigned` status is system-managed: cannot be set on update unless the driver already has an assignment. Changing an assigned driver to another status removes the assignment.
- `DELETE` returns 409 if the driver has associated trips or a current bus assignment; otherwise deletes the driver record only. Linked user account and roles are intentionally left untouched.

### Error handling

- All handled errors use `ApiResponse` envelope. Unexpected exceptions are reported server-side and return generic 500 messages (`Unable to create bus.`, etc.) without SQL, stack traces or credentials.
- Validation failures return 422 with field-level `errors`.
- Status codes used: 200, 201, 401, 403, 404, 409, 422, 500.

## 5. Flutter implementation

### Core/services

- `lib/core/api_config.dart`: added admin bus/driver list, detail and assignment paths.
- `lib/services/api_service.dart`: added `delete(path, {token})` preserving headers/timeout/error mapping.
- `lib/services/auth_service.dart`: added `fetchBuses`, `fetchBus`, `createBus`, `updateBus`, `updateBusStatus`, `deleteBus`, `assignDriver`, `unassignDriver`, `fetchDrivers`, `fetchDriver`, `createDriver`, `updateDriver`, `updateDriverStatus`, `deleteDriver`; uses existing token handling, clears session on 401, and maps safe error messages.
- `lib/models/bus.dart`: `Bus`, `AssignedDriver`, `DriverUserSummary` parsing and display helpers.
- `lib/models/driver.dart`: `Driver`, `AssignedBus` parsing and helpers.

### Screens

- `lib/screens/admin_bus_list_screen.dart`: loading, error/retry, empty, list cards with bus details, status badge and assigned driver; Add/Edit/Deactivate-Activate/Delete actions with confirmations; success/error banners; session-expiry redirect.
- `lib/screens/bus_form_screen.dart`: add/edit bus form with fields bus number, name, capacity, type, status; local validation, loading state, API error banner, cancel and unauthorized redirect.
- `lib/screens/admin_driver_list_screen.dart`: driver list with linked user, licence, experience, availability status, assigned bus; Add/Edit/toggle/Delete actions with confirmations; banners and retry.
- `lib/screens/driver_form_screen.dart`: create new user or link existing user switch; new-account fields name/email/password/phone/user status; driver fields code/licence/expiry/experience/availability; local validation; edit screen shows read-only linked user card and sends restricted update payload.
- `lib/screens/driver_assignment_screen.dart`: loads active buses and drivers in parallel; active bus selector, current assignment card, remove confirmation, available driver selector, assign/change driver action, available driver list, empty/loading/error states, conflict/error banner and session-expiry redirect.
- `lib/screens/admin_dashboard_screen.dart`: added Fleet Management section with tiles to Buses, Drivers and Driver Assignment; existing dashboard sections preserved.

### Existing functionality preservation

- Existing Day 04-11 Flutter screens/widgets and test suite continued to pass.
- Existing public Day 08 bus endpoints remain unchanged.
- Existing admin dashboard/employee profile/auth flows remain intact.

## 6. Automated verification results

### Laravel backend

Command: `php artisan test` (in `trekso_backend`)

Result: **PASSED** — **69 tests, 69 passed, 876 assertions**, exit 0.

New Day 12 test files:

- `tests/Feature/Api/V1/BusManagementTest.php`: 8 tests, 110 assertions.
- `tests/Feature/Api/V1/DriverManagementTest.php`: 8 tests, 137 assertions.
- `tests/Feature/Api/V1/FleetAssignmentTest.php`: 9 tests, 92 assertions.
- New Day 12 total: 25 tests, 339 assertions.

Coverage includes: unauthenticated/forbidden access, validation, persistence, CRUD status codes, duplicate/conflict rules, assignment/replacement/unassignment, status-release behavior, missing records, restricted field rejection, linked user creation with role, delete constraints and MariaDB/MySQL/SQLite-compatible transaction locking behavior. Tests run on in-memory SQLite via `phpunit.xml`.

### Flutter

Commands (in `trekso_employee_app`, run sequentially):

- `flutter test` -> **PASSED**, **79 tests, 79 passed**, exit 0 (51 pre-existing tests + 28 new Day 12 tests).
- `flutter analyze` -> **PASSED**, `No issues found!`, exit 0.
- `flutter analyze lib test` -> **PASSED**, `No issues found!`, exit 0.

New Flutter test file `test/admin_fleet_test.dart` has 28 tests covering:

- `Bus`/`Driver` model parsing, malformed payload rejection and status helpers.
- `AuthService` admin fleet request methods, paths, headers, payloads, DELETE transport, 401 session clearing, validation/conflict/malformed-response mapping, token-missing local failure.
- Admin dashboard fleet navigation tiles.
- Bus list loading/data/empty/error/403/401, add form validation/create, edit with 422 API error then successful update, deactivate/reactivate/delete confirmations.
- Driver list display, add form new-user validation/create, link-existing-user validation/create, edit read-only linked user and restricted update payload, deactivate/reactivate/delete conflicts.
- Driver assignment load, change driver, assign to unassigned bus, remove assignment, empty states, conflict/load-error recovery, 401 redirect.
- Narrow 320px layout overflow checks for fleet screens and forms.

## 7. Live MySQL HTTP smoke test

A local Laravel server was started on `127.0.0.1:8001` against local MySQL and exercised with real HTTP requests using the seeded synthetic admin account (`admin@example.com` from `Day09TestAccountSeeder`).

Result: **PASSED** — **34 checks passed, 0 failed**.

Verified live:

1. Unauthenticated admin buses -> 401 envelope.
2. Admin login -> 200 with Bearer token.
3. Admin bus list -> 200 with `assigned_driver` field.
4. Create bus -> 201; duplicate bus number -> 422.
5. Update bus -> 200; invalid capacity -> 422.
6. Create driver with new user account -> 201 (`Available`).
7. Assign available driver to active bus -> 200; driver becomes `Assigned` with `assigned_bus`.
8. Re-assign same driver -> 409; delete assigned bus -> 409; delete assigned driver -> 409.
9. Restricted driver field update (`email`) -> 422.
10. Unassign driver -> 200 with `assigned_driver: null`; driver returns `Available`; second unassign -> 404.
11. Manual driver `Leave` -> 200; assigning non-available driver -> 409.
12. Manual driver `Available` -> 200; re-assign -> 200.
13. Bus status `Maintenance` -> 200 releases assignment; driver returns `Available`; assigning to Maintenance bus -> 409.
14. Bus status `Active` -> 200; re-assign -> 200; final unassign -> 200.
15. Delete unassigned bus -> 200; deleted bus GET -> 404; delete unassigned driver -> 200; deleted driver GET -> 404.
16. Non-numeric driver id -> 404.
17. Admin logout -> 200; revoked token -> 401.

Cleanup: synthetic bus, driver, linked user/role pivot and verification token were removed. Live database counts restored to baseline: users 12, buses 3, drivers 2, assignments 0, personal access tokens 6, user-role rows 11. No pre-existing data was changed.

## 8. Authorization verification summary

| Check | Backend tests | Live HTTP |
|---|---|---|
| Missing/invalid token -> 401 envelope | PASSED | PASSED |
| Revoked/logged-out token -> 401 | PASSED | PASSED |
| Admin token -> allowed | PASSED | PASSED |
| Non-admin role -> 403 envelope | PASSED | NOT RUN (HTTP; covered by tests) |
| Role spoofing via query/header | PASSED | NOT RUN |
| Non-numeric route id -> 404 | PASSED | PASSED |

## 9. Created and modified files

### Backend modified

- `trekso_backend/app/Http/Controllers/Api/V1/BusController.php`
- `trekso_backend/app/Models/Bus.php`
- `trekso_backend/app/Models/Driver.php`
- `trekso_backend/routes/api.php`

### Backend created

- `trekso_backend/app/Http/Controllers/Api/V1/DriverController.php`
- `trekso_backend/app/Models/BusDriverAssignment.php`
- `trekso_backend/app/Support/FleetPresenter.php`
- `trekso_backend/database/migrations/2026_12_30_000001_create_bus_driver_assignments_table.php`
- `trekso_backend/tests/Feature/Api/V1/BusManagementTest.php`
- `trekso_backend/tests/Feature/Api/V1/DriverManagementTest.php`
- `trekso_backend/tests/Feature/Api/V1/FleetAssignmentTest.php`

### Flutter modified

- `trekso_employee_app/lib/core/api_config.dart`
- `trekso_employee_app/lib/services/api_service.dart`
- `trekso_employee_app/lib/services/auth_service.dart`
- `trekso_employee_app/lib/screens/admin_dashboard_screen.dart`

### Flutter created

- `trekso_employee_app/lib/models/bus.dart`
- `trekso_employee_app/lib/models/driver.dart`
- `trekso_employee_app/lib/screens/admin_bus_list_screen.dart`
- `trekso_employee_app/lib/screens/bus_form_screen.dart`
- `trekso_employee_app/lib/screens/admin_driver_list_screen.dart`
- `trekso_employee_app/lib/screens/driver_form_screen.dart`
- `trekso_employee_app/lib/screens/driver_assignment_screen.dart`
- `trekso_employee_app/test/admin_fleet_test.dart`

### Documentation

- `docs/Day_12_Bus_Driver_Management_Report.md` (this report)
- `README.md` (Day 12 pointer added)

## 10. Manual testing performed

- Live HTTP end-to-end flow against local Laravel + MySQL with real authentication token and real database mutations/cleanup (section 7): **PASSED**.
- Automated widget tests exercise Flutter form inputs, dropdowns, dialogs, API requests, error/empty/loading states and narrow layout: **PASSED**.
- Manual device/emulator visual walkthrough: **NOT RUN** in this environment.

## 11. Required screenshots for submission

The following screenshots should be captured from a running Flutter app connected to the Laravel backend (emulator or device):

1. Admin Dashboard showing the Fleet Management section (Buses, Drivers, Driver Assignment tiles).
2. Bus list with seeded/created buses, status badges and assigned driver information.
3. Add Bus form with validation errors visible (required/capacity validation).
4. Edit Bus form pre-filled for an existing bus.
5. Driver list with linked user, licence and availability status, including assigned bus.
6. Add Driver form - Create new user account mode with validation errors and success state.
7. Add Driver form - Link existing user ID mode.
8. Edit Driver form showing read-only linked user account and driver details.
9. Driver Assignment screen before assignment: active bus selected with no assigned driver and available drivers list.
10. Driver Assignment screen after assignment: current driver card visible and bus/driver statuses updated.
11. Driver Assignment screen after removing assignment (or conflict error banner when assigning unavailable driver / non-active bus).
12. Normal-width success feedback banner (e.g., bus/driver created/updated/deleted).
13. 401 session-expired redirect to Login screen and 403/unauthorized message for non-admin access if demonstrated.
14. Narrow phone-width (320-360px) view of bus list/form, driver list/form and assignment screen confirming no overflow.

Note: screenshots are not embedded in this repository because no emulator/device was available for manual capture; the automated suite verified widget rendering and overflow behavior.

## 12. Git branch, commit and push

- Branch: `feature/day-12-bus-driver-management`
- Base: `feature/day-11-employee-management`
- Commit message: `feat: implement day 12 bus and driver management`
- Scope: only Day 12 backend, Flutter, tests and documentation files listed in section 9. Pre-existing unrelated working-tree changes were not staged or committed.
- Push: performed after full verification to `origin/feature/day-12-bus-driver-management` (no merge/PR created).
- Final commit SHA and push verification are recorded in the final submission response (`git log -1`, `git status`).

## 13. Remaining limitations and follow-ups

- Manual UI walkthrough on a physical device/emulator and the screenshot set in section 11 are pending manual execution.
- `flutter build apk`/release packaging was not rerun for Day 12; Day 11 debug APK build was previously passing and Day 12 adds only Dart/Flutter code covered by `flutter analyze` and `flutter test`. Run an Android debug build before device demo if needed.
- Existing Postman collections were not expanded with Day 12 requests; equivalent live HTTP verification was executed directly and automated tests cover request/response contracts.
- Driver status `On Trip` remains a manual availability value; Day 12 deliberately does not mutate historical `trips` or compute trip-based availability automatically.
- Deleting a driver deletes only the driver profile; the linked user account and roles remain by design and are managed separately.
- Existing Day 08 public `/api/v1/buses` endpoints remain unauthenticated for backwards compatibility and are unchanged; admin screens use the protected `/api/v1/admin/*` endpoints.
