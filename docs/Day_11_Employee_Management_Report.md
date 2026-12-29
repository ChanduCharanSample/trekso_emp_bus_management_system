# Day 11 Employee Management

## 1. Objective and implemented functionality

Day 11 completes the employee profile API and integrates an employee phone editor into the Flutter employee profile.

Implemented functionality:

- Employee profile GET API using the authenticated Sanctum user and linked Employee record.
- Employee profile PUT API that updates only the authenticated user's `users.phone` value.
- Server-side validation and rejection of unsupported or restricted fields.
- Flutter employee profile view loaded through the existing `AuthService` and `ApiService` layers.
- Phone edit screen with pre-filled value, local validation, cancel, loading, server validation feedback and success feedback.
- Employee profile refresh from the PUT response and existing profile navigation retained.
- Postman examples and expanded automated test coverage for authentication, authorization, isolation, validation and Flutter profile flows.

No schema changes were made. The existing schema uses `users.phone` and `employees.office_location`; no address column was invented.

## 2. GET and PUT API details

### GET `/api/v1/employee/profile`

- Middleware: `auth:sanctum`, `role:employee`.
- Identity source: `$request->user()->employee`; no client-supplied employee or user identifier is accepted.
- Success: HTTP 200 with `success: true`, message `Employee profile retrieved successfully.` and data containing:
  `id`, `employee_code`, `name`, `email`, `phone`, `department`, `designation`, `office_location`, `joining_date`.
- Missing linked employee record: HTTP 404, `{ "success": false, "message": "Employee profile not found.", "errors": null, "data": null }`.

### PUT `/api/v1/employee/profile`

- Middleware: `auth:sanctum`, `role:employee`.
- Accepted body: `phone` only. `phone` is required to be present, nullable, a string, at most 20 characters, and must match `^[+]?[0-9][0-9 ()-]*$` after Laravel request normalization.
- `{"phone": null}` clears the phone; the Flutter editor sends `null` when the field is cleared.
- Any other body field (for example `employee_id`, `user_id`, `employee_code`, `role`, `status`, `department`, `name`, `email` or `password`) returns HTTP 422 with the field listed in `errors`.
- Success: HTTP 200 with message `Employee profile updated successfully.` and the same profile data structure as GET.
- Missing linked employee record: HTTP 404 with the same controlled not-found envelope as GET; no phone change is written.

All API responses use the existing `ApiResponse` envelope (`success`, `message`, optional `data`, and `errors` on failures).

## 3. Authentication and role authorization

Verified in both PHPUnit on in-memory SQLite and live HTTP requests against the local Laravel app with MySQL:

| Check | PHPUnit | Live HTTP |
|---|---|---|
| GET without token -> 401 `Unauthenticated.` envelope | PASSED | PASSED |
| PUT without token -> 401 `Unauthenticated.` envelope | PASSED | PASSED |
| Invalid bearer token -> 401 | PASSED | PASSED |
| Expired Sanctum token -> 401 | PASSED | NOT RUN |
| Revoked/logged-out token -> 401 | PASSED | PASSED |
| Valid Employee token -> 200 profile | PASSED | PASSED |
| Admin role -> 403 `Forbidden.` envelope | PASSED | PASSED |
| Driver role -> 403 `Forbidden.` envelope | PASSED | PASSED |
| User with no role -> 403 `Forbidden.` envelope | PASSED | NOT RUN |
| Admin with spoofed `role` query / `X-Role` header -> 403 | PASSED | PASSED |

Authentication remains on Laravel Sanctum (`auth:sanctum`) and the existing `role:employee` middleware remains registered and executed before the controller. Role values supplied by the client are never trusted.

## 4. Employee isolation verification

Status: **PASSED** (PHPUnit 12-test profile suite and live MySQL HTTP requests).

- Two independent employees were used for automated isolation checks, and two seeded live employees with valid Employee roles and employee links were used for live checks:
  - Employee A: `EMP-0001`
  - Employee B: `EMP-0002`
- GET with Employee A token returns only Employee A, including when Employee B's `employee_id`, `id`, `user_id`, `employee_code` and `email` are supplied as query parameters or headers.
- GET response does not contain Employee B's code, email or phone.
- PUT with Employee A token and Employee B's `employee_id` or `user_id` in the query string is rejected with HTTP 422; neither employee is changed.
- PUT with Employee A token and Employee B's `employee_id` in the JSON body is rejected with HTTP 422; neither employee is changed.
- A valid PUT with Employee A token updates only Employee A's phone; Employee B's profile remains byte-for-byte unchanged.
- Live check temporarily changed Employee A's phone to a synthetic value and restored the original value; Employee A's final profile matched the original snapshot and Employee B was unchanged.
- No insecure employee-ID profile endpoint was introduced. The pre-existing Day 08 public `/api/v1/employees` endpoints were left unchanged for compatibility and are outside Day 11 scope (see Remaining limitations).

## 5. Validation and restricted-field verification

Status: **PASSED** (PHPUnit and live HTTP).

- Valid phone updates accepted: digits, spaces, parentheses, hyphens and optional leading `+`.
- Phone cleared with `phone: null`.
- Missing `phone` -> 422 `Validation failed.` with `phone` error.
- Invalid phone values -> 422: text, `+`, exceeding 20 characters, embedded letters, double plus, integer, array.
- Malformed JSON body -> 422 validation envelope.
- Restricted fields rejected with 422 and their own `errors` key: `user_id`, `employee_id`, `id`, `employee_code`, `name`, `email`, `password`, `status`, `role`, `roles`, `is_admin`, `permissions`, `department`, `designation`, `office_location`, `joining_date`.
- After every rejected request, the phone, name, email, password hash, status, role assignments, employee code and employment fields remained unchanged in the database.
- Laravel `ConvertEmptyStringsToNull` normalizes an empty string phone to `null`, which clears the phone; the Flutter editor explicitly sends `null` for an empty field.
- API versioning remains `/api/v1`; controller, routes and middleware were not modified during this verification pass.

## 6. MySQL relationship verification

Status: **PASSED** for connection and relationship checks, with pre-existing test-account inconsistencies documented below.

- Live connection: MySQL `8.0.46` at `127.0.0.1:3306`, database `trekso_employee_bus_management`.
- Live table checks confirmed `users.phone` and `employees.office_location` exist; no schema or data structure change was required.
- Live counts: 12 users, 6 employees, 3 roles, 11 user-role rows, 4 pre-existing personal access tokens after cleanup of verification tokens.
- Roles: `Admin`, `Employee`, `Driver`.
- Referential orphan checks: 0 employees without a user, 0 user-role rows without a user, 0 user-role rows without a role.
- Valid seeded employee accounts verified:
  - `EMP-0001` linked to the seeded employee-role account for Ravi Kumar.
  - `EMP-0002` linked to the seeded employee-role account for Meena Sharma.
  - Both accounts used for live verification have an `Employee` role and a valid `employees` row.
- Pre-existing test-account inconsistencies identified and **not silently modified**:
  - `rahul@example.com` (user_id 27) has the `Employee` role but no `employees` row, and its stored password does not match the synthetic Day 09 seeder constant (live login attempt returned 401). Its missing-profile GET/PUT HTTP 404 behavior was verified with a temporary Sanctum token, which was deleted afterward; its phone remained unchanged.
  - `test.employee@example.com` (user_id 26) has employee `TEST001` but no assigned role.
  - `arjun@example.com` (user_id 28) has the `Driver` role but no `drivers` row.
- No live user, employee, role or user-role row was added, deleted or intentionally changed. The only live data mutation was the temporary Employee A phone update, which was restored and verified; all verification tokens were logged out or deleted.

## 7. Laravel full-suite results

Status: **PASSED**

- `php artisan test` -> **44 tests, 44 passed, 537 assertions**, exit 0.
- `tests/Feature/Api/V1/EmployeeProfileTest.php` -> **12 tests, 12 passed, 207 assertions**.
- PHP syntax check on the changed test file -> PASSED.
- Laravel Pint `--test` on the changed test file -> PASSED.
- Existing test files were not deleted, skipped, weakened or rewritten.
- PHPUnit runs against the in-memory SQLite configuration from `phpunit.xml`; live HTTP checks ran against MySQL as described in section 6.

Baseline environment issue resolved: the first full-suite run had 1 error in the unrelated `ExampleTest` (`Unsupported cipher or incorrect key length`) caused by a malformed local ignored `.env` `APP_KEY` (decoded key length was invalid). Regenerating the local key with `php artisan key:generate --force` fixed `ExampleTest`; no tracked file or secret was written to Git.

## 8. Flutter full-suite results

Status: **PASSED**

- `flutter test` -> **51 tests, 51 passed**, exit 0.
- Previously reported 47-test suite passed as-is; 4 additional Day 11 widget tests were added for:
  - pre-filled phone on edit, success snackbar, Authorization header and PUT payload;
  - cancel edit without saving or sending PUT;
  - local invalid phone validation without sending PUT;
  - server 422 validation feedback;
  - network error message and successful retry.
- Existing Day 04-10 tests remain passing.

## 9. Flutter analysis results

- `flutter analyze lib test` -> **PASSED**, `No issues found!` (exit 0).
- `flutter analyze` (whole project) -> **FAILED (exit 1)** with 16 pre-existing warnings, all confined to `dart_practices/*`; zero issues in `lib/` or `test/`. These warnings were not introduced by Day 11 and the unrelated `dart_practices` files were intentionally left untouched.

## 10. Android build results

Status: **PASSED**

- `flutter build apk --debug` -> exit 0, `Built build\app\outputs\flutter-apk\app-debug.apk`.
- Artifact: `trekso_employee_app/build/app/outputs/flutter-apk/app-debug.apk` (ignored build output, not committed).

## 11. Postman verification status

- Collection: `docs/postman/Employee_Bus_Management_API_V1.postman_collection.json`.
- JSON structure validation: **PASSED**.
- Secret scan: **PASSED** — no literal bearer tokens, JWT-like tokens, known development passwords or password literals in the collection.
- Variables: `base_url`, `employee_email` (empty placeholder), `employee_password` (empty placeholder), `employee_token` (empty placeholder).
- Day 11 examples included:
  - Login success (200).
  - GET Employee Profile success (200), Unauthorized (401), Missing employee profile (404).
  - PUT Employee Phone success (200), Validation failed (422, corrected to use an invalid phone body), Restricted field rejected (422).
- Actual Postman/Newman collection execution: **NOT RUN** (Postman/Newman runner is not available in this environment). Equivalent live HTTP requests were executed directly against the local app and MySQL, covering the same status codes and payloads.

## 12. Bugs identified and fixes applied

1. **Backend Day 11 test coverage gap** — `EmployeeProfileTest` had only 3 tests and did not cover authentication, token expiry/revocation, role enforcement, cross-employee isolation, restricted-field mass assignment or missing profile relationships. Expanded to 12 tests and 207 assertions; all pass.
2. **Flutter Day 11 test coverage gap** — added assertions for pre-filled phone and success feedback plus tests for cancel, local validation, server 422 feedback and network-error retry; total suite increased from 47 to 51 passing tests.
3. **Postman validation example mismatch** — the saved "Validation failed" example showed an invalid-phone 422 response but its original request body contained a valid phone. Corrected the request body to an invalid phone value; added Login, 401 and 404 examples plus the missing token/credential variable placeholders and restricted-field example.
4. **Baseline Laravel `ExampleTest` environment failure** — malformed local ignored `.env` `APP_KEY` caused an encryption key-length error. Regenerated the local key; the full suite now passes. No tracked configuration or secret was changed.
5. **No production defect found** in `EmployeeProfileController`, Day 11 routes, `RoleMiddleware`, `AuthService`, `ApiService` or Flutter profile screens. No production code changes were required.

## 13. Remaining limitations

- Postman/Newman execution is **NOT RUN**; collection structure and examples are validated and equivalent live HTTP checks passed.
- Manual UI verification on a physical device or emulator was **NOT RUN**; profile flows were verified through automated Flutter widget tests only.
- Whole-project `flutter analyze` still exits 1 due to 16 pre-existing warnings in unrelated `dart_practices/*` files; Day 11 scope (`lib`, `test`) is clean.
- Pre-existing Day 08 public `/api/v1/employees` endpoints remain unauthenticated for backward compatibility; they are not used by the Day 11 profile feature and were not changed.
- Pre-existing live test-account inconsistencies remain documented but unmodified (see section 6).

## 14. Final completion status

**FULLY COMPLETED**

All mandatory Day 11 acceptance checks passed: GET/PUT employee profile behavior, Sanctum authentication, Employee role authorization, cross-employee isolation, restricted-field rejection, live MySQL relationship verification, full Laravel suite (44 tests / 537 assertions), full Flutter suite (51 tests), `flutter analyze lib test`, and Android debug APK build. Postman examples are correct and structurally validated. Remaining items are explicitly documented as out of scope, baseline, or not executed.
