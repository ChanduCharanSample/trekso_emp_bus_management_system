# Trekso Employee Bus Management System – Day 08 Implementation Report

**Project:** Trekso Employee Bus Management System  
**Company:** Trekso Private Limited  
**Scope:** Day 08 – Laravel Routing, Controllers and REST API Implementation  
**Backend:** Existing Laravel 13.46.0 / PHP 8.6.0 project in `trekso_backend`  
**Database:** MySQL (`trekso_employee_bus_management`) with Day 07 schema and seed data preserved  
**Date:** 22 December 2026

---

## 1. Day 08 Objective

Implement the Day 08 versioned REST API on top of the existing Day 07 Laravel backend without rebuilding the project or changing its database schema.

The objectives completed were:

- Configure version `v1` API routes using Laravel controller-based routing.
- Create `EmployeeController`, `BusController` and `TripController` under `App\Http\Controllers\Api\V1`.
- Retrieve employees, buses and trips from MySQL through the existing Eloquent models.
- Implement validated, transactional employee creation using the existing `users` and `employees` tables.
- Return a consistent JSON envelope for successful, error and validation responses.
- Provide consistent API exception handling without exposing SQL errors, stack traces or password data.
- Add database-backed Laravel feature tests for the required scenarios.
- Create an importable Postman Collection v2.1 file covering success, validation and not-found scenarios.
- Verify the implementation with PHP lint, Artisan commands, automated tests and manual HTTP checks.
- Preserve all Day 07 work and existing database records.

---

## 2. REST API Fundamentals

**API (Application Programming Interface):** A defined contract that allows two software systems to communicate. In this project, the Flutter employee application will communicate with the Laravel backend through HTTP JSON endpoints.

**REST API:** An architectural style for APIs in which business entities such as employees, buses and trips are exposed as resources at URLs, and standard HTTP methods indicate the intended operation. REST requests are stateless: each request contains all information required to process it (for example, headers and, for writes, a request body).

**HTTP request:** A client message containing:

- HTTP method (for example `GET` or `POST`).
- URL / endpoint (for example `http://127.0.0.1:8000/api/v1/employees`).
- Request headers (for example `Accept: application/json` and `Content-Type: application/json`).
- Optional request body (JSON for this API).

**HTTP response:** The server reply containing:

- HTTP status code (for example `200`, `201`, `404`, `422`).
- Response headers (for example `Content-Type: application/json`).
- Response body (JSON in this API).

**JSON (JavaScript Object Notation):** A lightweight text data format using objects, arrays, strings, numbers, booleans and `null`. It is the request and response representation used by all endpoints implemented on Day 08.

**Request headers and request body:** Headers carry metadata. `Accept: application/json` asks for a JSON response; `Content-Type: application/json` declares that the request body is JSON. Only write operations such as `POST /api/v1/employees` require a request body; `GET` requests do not.

---

## 3. HTTP Methods and Status Codes

### HTTP methods used or documented

| Method | Purpose | Bus Management Example |
|---|---|---|
| `GET` | Read a resource or collection without changing server state. | `GET /api/v1/employees` lists employees; `GET /api/v1/buses/1` reads one bus. |
| `POST` | Create a new resource. | `POST /api/v1/employees` creates a user account and linked employee profile. |
| `PUT` | Replace an existing resource completely. | Would replace an employee's or bus's full details. Not part of Day 08 scope. |
| `PATCH` | Partially update an existing resource. | Would change only a bus status or employee office location. Not part of Day 08 scope. |
| `DELETE` | Remove a resource. | Would delete a booking or trip. Not part of Day 08 scope. |

Day 08 implements `GET` endpoints for reads and one `POST` endpoint for creation. No PUT, PATCH or DELETE routes were added because they are outside the required endpoint list.

### HTTP status codes and bus-management examples

| Status | Meaning | Example in Employee Bus Management System |
|---|---|---|
| `200 OK` | Request succeeded and a response body is returned. | `GET /api/v1/employees` returns the employee list in `data`. |
| `201 Created` | A new resource was created successfully. | `POST /api/v1/employees` with valid data returns the created employee and linked user. |
| `204 No Content` | Success with no response body. | Appropriate for a future successful `DELETE` of a booking; not used by Day 08 endpoints. |
| `400 Bad Request` | The client sent a malformed or invalid request. | A malformed JSON request body sent to an API endpoint; handled with the standard error envelope under `api/v1/*`. |
| `401 Unauthorized` | Authentication is missing or invalid. | Calling the existing Sanctum-protected `/api/user` without a valid token; API v1 unauthenticated exceptions return `Unauthenticated.` |
| `403 Forbidden` | The request is authenticated but not permitted. | An authenticated employee attempting an action reserved for an administrator; handled with `Forbidden.` where applicable. |
| `404 Not Found` | The requested resource or route does not exist. | `GET /api/v1/employees/999999` returns `Employee not found.`; `GET /api/v1/buses/999999` returns `Bus not found.`; unknown `/api/v1/*` routes return `Resource not found.` |
| `422 Unprocessable Entity` | The request was syntactically valid but failed validation. | `POST /api/v1/employees` with an empty body or an invalid email returns `Validation failed.` with field errors. |
| `500 Internal Server Error` | An unexpected server error occurred. | A database failure during employee creation returns the generic message `Unable to create employee.` or `Internal server error.` without technical details. |

---

## 4. API Versioning and Routing

- The project uses **Laravel 13.46.0**.
- `bootstrap/app.php` already registered `routes/api.php` through the `api:` parameter of `withRouting()`, so Laravel automatically applies the `/api` prefix to every route in that file.
- To avoid a duplicate prefix, the v1 routes in `routes/api.php` use `Route::prefix('v1')` rather than `api/v1`.
- The existing `/api/health` and Sanctum-protected `/api/user` routes were preserved unchanged.
- The v1 group uses the name prefix `api.v1.`, controller class references and numeric constraints (`whereNumber('id')`) for `{id}` route parameters.
- No new authentication scheme was introduced and no existing route was removed or overwritten.

Registered v1 routes:

```php
Route::prefix('v1')->name('api.v1.')->group(function () {
    Route::get('/employees', [EmployeeController::class, 'index'])->name('employees.index');
    Route::get('/employees/{id}', [EmployeeController::class, 'show'])->whereNumber('id')->name('employees.show');
    Route::post('/employees', [EmployeeController::class, 'store'])->name('employees.store');

    Route::get('/buses', [BusController::class, 'index'])->name('buses.index');
    Route::get('/buses/{id}', [BusController::class, 'show'])->whereNumber('id')->name('buses.show');

    Route::get('/trips', [TripController::class, 'index'])->name('trips.index');
});
```

Actual `php artisan route:list --path=api` result (8 routes):

```text
GET|HEAD  api/health .......................... routes/api.php:13
GET|HEAD  api/user ............................ routes/api.php:9
GET|HEAD  api/v1/buses ........................ api.v1.buses.index › Api\V1\BusController@index
GET|HEAD  api/v1/buses/{id} ................... api.v1.buses.show › Api\V1\BusController@show
GET|HEAD  api/v1/employees .................... api.v1.employees.index › Api\V1\EmployeeController@index
POST      api/v1/employees .................... api.v1.employees.store › Api\V1\EmployeeController@store
GET|HEAD  api/v1/employees/{id} ............... api.v1.employees.show › Api\V1\EmployeeController@show
GET|HEAD  api/v1/trips ........................ api.v1.trips.index › Api\V1\TripController@index

Showing [8] routes
```

**Screenshot Placeholder 01 – API route list:** _Insert screenshot of the `php artisan route:list --path=api` output here._

---

## 5. Controller Implementation

Three versioned controllers were created in `trekso_backend/app/Http/Controllers/Api/V1/`. They use the existing Day 07 Eloquent models (`Employee`, `User`, `Bus`, `Trip`) and a shared response helper, `App\Support\ApiResponse`. No controller contains hardcoded records.

### EmployeeController

- `index()`: Loads employees with `Employee::with('user:id,name,email,phone,status')->orderBy('id')->get()`. The constrained eager load selects only safe user columns, so the password hash is never queried or returned. Returns `200` with `Employees retrieved successfully.`
- `show(string $id)`: Finds the employee by ID with the same safe user relation. Returns `200` with `Employee retrieved successfully.` or `404` with `Employee not found.`
- `store(Request $request)`: Validates the schema-backed fields, rejects invalid data with `422`, and creates the linked `users` and `employees` records inside a database transaction. Returns `201` with `Employee created successfully.` or a safe `500` error on an unexpected failure.

**Screenshot Placeholder 02 – EmployeeController implementation:** _Insert screenshot of `app/Http/Controllers/Api/V1/EmployeeController.php` here._

### BusController

- `index()`: Returns all buses ordered by ID as a JSON collection with `200` and `Buses retrieved successfully.`
- `show(string $id)`: Returns one bus with `200` and `Bus retrieved successfully.`, or `404` with `Bus not found.`

**Screenshot Placeholder 03 – BusController implementation:** _Insert screenshot of `app/Http/Controllers/Api/V1/BusController.php` here._

### TripController

- `index()`: Loads trips with `Trip::with(['route', 'bus', 'driver'])->orderBy('id')->get()` so each trip includes its route, bus and driver details. Returns `200` with `Trips retrieved successfully.`

**Screenshot Placeholder 04 – TripController implementation:** _Insert screenshot of `app/Http/Controllers/Api/V1/TripController.php` here._

---

## 6. Employee Creation and Validation

### Schema inspection

The live MySQL schema and Day 07 migrations were inspected before implementation.

- `users`: `id`, `name`, `email` (unique), `password`, `phone` (nullable), `status` (nullable, default `Active`), timestamps.
- `employees`: `id`, `user_id` (unique, references `users`), `employee_code` (unique), `department` (nullable), `designation` (nullable), `office_location` (nullable), `joining_date` (nullable date), `created_at`.

Employee creation therefore requires both a `users` row and a linked `employees` row. No schema changes, migrations or new columns were added, and no fields outside these tables were introduced.

### Validation rules

| Field | Source Table | Rules | Notes |
|---|---|---|---|
| `name` | `users.name` | `required`, `string`, `max:100` | Mandatory user name |
| `email` | `users.email` | `required`, `string`, `email`, `max:150`, `unique:users,email` | Format and uniqueness checked |
| `password` | `users.password` | `required`, `string`, `min:8`, `max:255` | Hashed before storage; never returned |
| `phone` | `users.phone` | `nullable`, `string`, `max:20` | Optional |
| `status` | `users.status` | `nullable`, `string`, `max:20` | Defaults to `Active` when omitted |
| `employee_code` | `employees.employee_code` | `required`, `string`, `max:50`, `unique:employees,employee_code` | Mandatory unique employee code |
| `department` | `employees.department` | `nullable`, `string`, `max:100` | Optional |
| `designation` | `employees.designation` | `nullable`, `string`, `max:100` | Optional |
| `office_location` | `employees.office_location` | `nullable`, `string`, `max:150` | Optional |
| `joining_date` | `employees.joining_date` | `nullable`, `date_format:Y-m-d` | Optional ISO date |

### Transactional creation flow

1. Validate the request with Laravel's validator. On failure return `422` with `Validation failed.` and errors grouped by field.
2. Inside `DB::transaction(...)`, create the `User` with the validated fields and `Hash::make($validated['password'])`, defaulting status to `Active`.
3. Create the linked `Employee` with `user_id` from the new user and the validated employee fields.
4. If either operation throws, the transaction rolls back, the exception is reported server-side, and a generic `500` response (`Unable to create employee.`) is returned.
5. On success, reload only safe user fields (`id`, `name`, `email`, `phone`, `status`) and return `201` with `Employee created successfully.`

The model's `password` field is hidden and the response never selects or serializes passwords, hashes, raw SQL or stack traces. `role` assignment was intentionally not added because it was not part of the existing employee creation requirements or requested Day 08 fields.

---

## 7. JSON Response Structure

All implemented v1 endpoints and v1 exception handlers use the `ApiResponse` helper to maintain one envelope.

### Successful response

```json
{
  "success": true,
  "message": "Employees retrieved successfully.",
  "data": []
}
```

### Error response

```json
{
  "success": false,
  "message": "Employee not found.",
  "errors": null,
  "data": null
}
```

### Validation response

```json
{
  "success": false,
  "message": "Validation failed.",
  "errors": {
    "email": ["The email field must be a valid email address."]
  },
  "data": null
}
```

- `success` is always boolean.
- `message` is a readable summary.
- Results are placed under `data` (collection, object or `null`).
- Field validation messages are placed under `errors`; errors are `null` for non-validation errors.
- Suitable HTTP status codes are used for every outcome.

---

## 8. Error Handling

- `bootstrap/app.php` renders JSON for `api/*` requests or requests that expect JSON.
- API v1 exception render callbacks convert framework exceptions into the standard envelope:
  - `ValidationException` → `422` with `Validation failed.` and field errors.
  - `AuthenticationException` → `401` with `Unauthenticated.`
  - `HttpExceptionInterface` → matching status (`400` Bad request, `401` Unauthenticated, `403` Forbidden, `404` Resource not found, `405` Method not allowed, other client/server statuses mapped safely).
  - Any other `Throwable` → `500` with `Internal server error.` and no technical detail.
- Controller-level not-found checks return domain-specific `404` messages (`Employee not found.`, `Bus not found.`).
- Employee creation catches transaction failures and returns `Unable to create employee.` with status `500`.
- Existing `/api/health` behavior and the existing `/api/user` route were preserved.
- Automated tests assert that employee and trip responses contain neither the string `password` nor bcrypt hashes, and that unknown v1 routes return the consistent `404` envelope.

---

## 9. API Endpoint Details

| # | Method | Endpoint | Route Name | Action | Success | Error Cases |
|---|---|---|---|---|---|---|
| 1 | `GET` | `/api/v1/employees` | `api.v1.employees.index` | `EmployeeController@index` | `200`, array of employees each with linked `user` (`id`, `name`, `email`, `phone`, `status`) | Validation n/a; server error `500` envelope |
| 2 | `GET` | `/api/v1/employees/{id}` | `api.v1.employees.show` | `EmployeeController@show` | `200`, employee object with linked safe `user` | `404` `Employee not found.`; non-numeric ID does not match route (`404`) |
| 3 | `POST` | `/api/v1/employees` | `api.v1.employees.store` | `EmployeeController@store` | `201`, created employee with linked safe `user`; password stored hashed | `422` validation errors (empty body, invalid email, duplicates, etc.); `500` generic failure |
| 4 | `GET` | `/api/v1/buses` | `api.v1.buses.index` | `BusController@index` | `200`, array of buses ordered by ID | Server error `500` envelope |
| 5 | `GET` | `/api/v1/buses/{id}` | `api.v1.buses.show` | `BusController@show` | `200`, bus object | `404` `Bus not found.` |
| 6 | `GET` | `/api/v1/trips` | `api.v1.trips.index` | `TripController@index` | `200`, array of trips with `route`, `bus` and `driver` relations | Server error `500` envelope |

Example employee list item shape (actual field set from MySQL):

```json
{
  "id": 1,
  "user_id": 2,
  "employee_code": "EMP-0001",
  "department": "Engineering",
  "designation": "Senior Software Engineer",
  "office_location": "Hyderabad HQ",
  "joining_date": "2022-04-11T00:00:00.000000Z",
  "created_at": "2026-12-21T10:17:46.000000Z",
  "user": {
    "id": 2,
    "name": "Ravi Kumar",
    "email": "ravi.kumar@trekso.test",
    "phone": "+91-9000000002",
    "status": "Active"
  }
}
```

---

## 10. Postman Test Cases and Actual Results

### Collection details

- **Name:** `Employee Bus Management System - API V1`
- **Location:** `docs/postman/Employee_Bus_Management_API_V1.postman_collection.json`
- **Format:** Postman Collection v2.1 (`https://schema.getpostman.com/json/collection/v2.1.0/collection.json`)
- **Collection variable:** `base_url = http://127.0.0.1:8000/api/v1`
- **Requests:** 10 total, covering all six required endpoints plus validation and not-found scenarios. Every request includes appropriate `Accept: application/json` headers; POST requests include `Content-Type: application/json` and JSON bodies.
- **Validation:** The exported file was parsed successfully with a JSON parser and its name, schema, base URL variable, request list and test scripts were checked.

> **Testing note:** Postman GUI was not used in this environment. The collection file was validated as JSON, and all scenarios were executed through equivalent HTTP requests using `curl.exe` against `php artisan serve` plus the automated Laravel test suite. No Postman GUI run is claimed.

| # | Postman Scenario | Request | Expected | Actual Result |
|---|---|---|---|---|
| 1 | GET All Employees | `GET {{base_url}}/employees` | `200`, `success: true`, array | `200`; 5 existing MySQL employees returned, no password fields. |
| 2 | GET Employee by ID | `GET {{base_url}}/employees/1` | `200`, employee object with linked user | `200`; employee `EMP-0001` returned with safe `user` object; no password fields. |
| 3 | GET Employee Not Found | `GET {{base_url}}/employees/999999` | `404`, error envelope | `404`; `{"success":false,"message":"Employee not found.","errors":null,"data":null}`. |
| 4 | POST Create Employee (Valid) | `POST {{base_url}}/employees` with synthetic JSON body | `201`, created employee, hashed password, persisted records | Verified against isolated disposable SQLite DB: `201`, employee id 6 and user id 9 created, `Hash::check('Manual@12345', ...)` true, records persisted; response contained no password. Existing MySQL data was not modified. |
| 5 | POST Create Employee (Empty Body) | `POST {{base_url}}/employees` with `{}` | `422`, errors for required fields | `422`; `Validation failed.`; error keys `name`, `email`, `password`, `employee_code`; no rows inserted. |
| 6 | POST Create Employee (Invalid Email) | `POST {{base_url}}/employees` with `email: "invalid-email"` | `422`, email error | `422`; `Validation failed.`; error key `email`; no rows inserted. |
| 7 | GET All Buses | `GET {{base_url}}/buses` | `200`, array | `200`; 3 seeded buses returned. |
| 8 | GET Bus by ID | `GET {{base_url}}/buses/1` | `200`, bus object | `200`; bus id 1 returned. |
| 9 | GET Bus Not Found | `GET {{base_url}}/buses/999999` | `404`, error envelope | `404`; `Bus not found.` with `errors: null` and `data: null`. |
| 10 | GET All Trips | `GET {{base_url}}/trips` | `200`, array with route, bus, driver relations | `200`; 3 seeded trips returned with `route`, `bus` and `driver` loaded. |

Additional verified scenarios:

- Duplicate email + employee code on isolated temp DB → `422` with `email` and `employee_code` errors.
- Unknown `/api/v1/unknown` route → `404` with `Resource not found.` (automated test).
- Existing `/api/health` → `200` unchanged.

**Screenshot Placeholder 05 – Employee listing in Postman:** _Insert screenshot of the Postman employee listing request/response here._

**Screenshot Placeholder 06 – Employee creation in Postman:** _Insert screenshot of the Postman valid employee creation request/response here._

**Screenshot Placeholder 07 – Validation failure in Postman:** _Insert screenshot of the Postman 422 validation failure response here._

**Screenshot Placeholder 08 – Bus API response:** _Insert screenshot of the Postman bus API response here._

**Screenshot Placeholder 09 – Trip API response:** _Insert screenshot of the Postman trips API response here._

---

## 11. Commands Executed

All commands were run from `trekso_backend` unless noted.

| Command | Result |
|---|---|
| `php -l` on all created/modified PHP files | Syntax OK for all files; 0 failures. |
| `php artisan optimize:clear` | Succeeded: cleared config, cache, compiled, events, routes and views caches. |
| `php artisan route:list --path=api` | 8 routes listed: 6 new v1 routes plus existing `api/health` and `api/user`. |
| `$env:APP_KEY='base64:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA='; php artisan test` | Passed: **16 tests, 211 assertions, 0 failed** (12 new API feature tests + 4 existing tests). Temporary process-level key only. |
| `php artisan serve --host=127.0.0.1 --port=8010 --no-reload` | Server started; `curl.exe` requests verified all read endpoints, validation-failure cases and `/api/health` against MySQL; server stopped afterwards. |
| Temporary SQLite DB migration/seed + `php artisan serve --port=8011 --no-reload` | Used to verify valid `POST /api/v1/employees` without altering MySQL; `201` and persisted records confirmed; temp DB deleted and server stopped. |
| `git` branch/status/remote inspection | Confirmed current Day 07 branch, unrelated Flutter/`.idea` changes, and remote branch list before Git operations. |
| Postman JSON parsing check (`ConvertFrom-Json`) | Valid JSON; collection name, schema, variable and 10 request definitions confirmed. |

**Screenshot Placeholder 10 – Automated test results:** _Insert screenshot of the `php artisan test` passed output here._

---

## 12. Files Created or Modified

### Created

- `trekso_backend/app/Support/ApiResponse.php`
- `trekso_backend/app/Http/Controllers/Api/V1/EmployeeController.php`
- `trekso_backend/app/Http/Controllers/Api/V1/BusController.php`
- `trekso_backend/app/Http/Controllers/Api/V1/TripController.php`
- `trekso_backend/tests/Feature/Api/V1/EmployeeApiTest.php`
- `trekso_backend/tests/Feature/Api/V1/BusApiTest.php`
- `trekso_backend/tests/Feature/Api/V1/TripApiTest.php`
- `docs/postman/Employee_Bus_Management_API_V1.postman_collection.json`
- `docs/Day_08_Implementation_Report.md`

### Modified

- `trekso_backend/routes/api.php` – added versioned v1 routes; preserved health and user routes.
- `trekso_backend/bootstrap/app.php` – added consistent JSON rendering for API v1 exceptions; preserved existing JSON expectation configuration.

### Not changed

- No database schema changes, migrations or seeders were added or modified.
- No existing models were modified.
- `.env` and credentials were not modified or committed.
- Existing Day 07 backend work and seeded MySQL records were preserved.
- Flutter application files and `.idea/` changes in the working tree were left untouched.

---

## 13. Problems Encountered and Resolutions

1. **SQLite PDO driver disabled for the configured test database.**
   - `phpunit.xml` uses SQLite `:memory:`, but `pdo_sqlite` was not enabled in the local PHP runtime, causing `could not find driver` during a migration check.
   - The existing `C:\php\ext\php_pdo_sqlite.dll` was present. The first INI edit matched a commented line and caused a duplicate-load warning.
   - Resolution: restored the backup at `C:\Users\pothi\AppData\Local\Temp\opencode\php.ini.backup_day08` and inserted `extension=pdo_sqlite` only after the active `extension=pdo_mysql` line in `C:\php\php.ini`. SQLite migrations and `php artisan test` then ran successfully. This local environment change is outside the repository and did not alter MySQL.

2. **Malformed pre-existing local `APP_KEY`.**
   - The local `.env` has a pre-existing malformed key and the task forbids modifying `.env`.
   - Resolution: test and temporary serve commands used a temporary process-level `APP_KEY` only; `.env` was left untouched.

3. **Preserving live MySQL Day 07 records during write-path testing.**
   - Valid `POST /api/v1/employees` inserts data; testing it against the shared MySQL database would add records to the preserved Day 07 dataset.
   - Resolution: MySQL manual checks were limited to read endpoints and validation-failure requests. The valid creation flow (including persistence and password hashing verification) was tested against a disposable SQLite database seeded with the existing seeders, then the temporary database was deleted. Automated feature tests use SQLite in-memory with `RefreshDatabase`. Post-verification MySQL counts confirmed Day 07 data remained unchanged.

4. **Remote target branch `develop` is not present.**
   - `origin` currently contains only `main`, `feature/day-06-mysql-schema-design`, `feature/day-07-laravel-migrations-seeders` and the newly pushed `feature/day-08-laravel-api-routing`; it has no `develop` branch.
   - GitHub CLI (`gh`) is also not installed, so a pull request cannot be opened from this environment.
   - Resolution: the Day 08 feature branch was pushed to `origin` without force. Creating a pull request targeting `develop` remains blocked until a `develop` branch exists on the remote and the PR is opened manually through the GitHub UI or another tool.

---

## 14. Final Verification Summary

- **PHP syntax:** Passed for all 9 created/modified PHP files (controllers, helper, routes, bootstrap, tests).
- **Route registration:** `php artisan route:list --path=api` shows 8 routes; all 6 required `/api/v1/*` endpoints are present with no duplicate `/api` prefix.
- **Automated tests:** `php artisan test` passed **16 tests, 211 assertions, 0 failed** (12 new API tests covering employees, buses, trips, validation, not-found and error envelope; 4 pre-existing tests remain passing).
- **Manual MySQL-backed HTTP checks:** GET employees `200` (5 records), GET employee 1 `200`, missing employee `404`, POST empty `422`, POST invalid email `422`, GET buses `200` (3), GET bus 1 `200`, missing bus `404`, GET trips `200` (3 with relations), GET `/api/health` `200`.
- **Valid creation check:** Isolated SQLite-backed server returned `201`, created linked user and employee records, stored a verifiable hashed password, and exposed no password. Temp database removed; server stopped.
- **Live MySQL integrity:** Post-verification counts remain: 8 users, 3 roles, 8 user_roles, 5 employees (`EMP-0001`–`EMP-0005`), 2 drivers, 3 buses, 2 routes, 5 stops, 3 trips, 5 bookings, 3 boarding records.
- **Postman collection:** Valid Collection v2.1 JSON at `docs/postman/Employee_Bus_Management_API_V1.postman_collection.json`, named `Employee Bus Management System - API V1`, with `base_url`, all required endpoints and scenario test scripts.
- **Documentation:** This consolidated report includes all required sections and 10 screenshot placeholders.
- **Git submission:** Day 08 work is committed and pushed on `feature/day-08-laravel-api-routing` (tracking `origin/feature/day-08-laravel-api-routing`), created from the Day 07 branch. Exactly 11 Day 08 files were committed; unrelated Flutter plugin-registrant changes and `.idea/` were preserved uncommitted, and `.env` was not committed. No pull request targeting `develop` was created because the remote has no `develop` branch and GitHub CLI (`gh`) is not installed; create `develop` and open the PR manually through GitHub UI after reviewing the branch.
