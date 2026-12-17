# TREKSO – Day 05 Report

## PHP Foundations, Laravel Project Structure & Environment Configuration

**Project:** Trekso Employee Bus Management System  
**Day:** 05  
**Backend:** PHP 8.6.0 + Laravel Framework 13.46.0 + Composer 2.11.4  
**Frontend:** Flutter 3.41.7 (Dart 3.11.5)  
**Branch:** `main` (synced with `origin/main` at `f481fcb`)

> This report covers the Day 05 backend deliverables. Secrets are excluded and
> `.env` remains untracked. Commit and push are handled separately after review.
>
> **Scope correction (16 December 2026):** The official Day 05 task sheet covers
> backend PHP/Laravel foundations only. The Flutter API integration that was
> initially implemented was removed during review as work beyond Day 05. The
> Laravel `/api/health` endpoint, its tests, PHP practices, environment/Git
> security and documentation remain. Sections 8–10 retain the historical record
> of the removed integration; Section 13 documents the cleanup and current
> validation results.

---

## 1. Existing Project Analysis

| Area | Finding |
| --- | --- |
| Repository layout | `trekso_backend/` (Laravel API) and `trekso_employee_app/` (Flutter app) |
| Frontend framework | Flutter; entry point `trekso_employee_app/lib/main.dart` → `TreksoEmployeeApp` → `LoginScreen` → `HomeScreen` |
| Frontend architecture | `lib/core/` (theme), `lib/screens/`, `lib/widgets/`, and previously empty `lib/models/`, `lib/services/`, `lib/utils/` folders |
| Existing API integration | None before Day 05: no HTTP package, no service classes, no API calls in the Flutter app |
| Backend framework | Laravel 13.46.0, entry point `trekso_backend/public/index.php`, bootstrapped by `trekso_backend/bootstrap/app.php` |
| Existing API routes | `GET /api/health` (existing health closure) and `GET /api/user` (`auth:sanctum`), plus `/up` framework health route |
| Controllers / Models / Services | Base `app/Http/Controllers/Controller.php`, default `app/Models/User.php`, `app/Providers/AppServiceProvider.php`; no business controllers/models/services yet (correct for the current schedule) |
| Database configuration | `trekso_backend/config/database.php`; default connection driven by `DB_CONNECTION` |
| Existing environment | `.env.example` only (Laravel default template, no `.env`); `.env` ignored by `trekso_backend/.gitignore` |
| Existing frontend tests | 6 Day-04 widget tests in `test/widget_test.dart` (all passing before and after Day 05) |
| Previous work preserved | Login, Home, Profile, Widget Demo screens, theme, widgets and their tests remain intact. A temporary "Backend Connection" card was added during Day 05 and later removed during scope review, restoring Home to its Day-04 state |

### Database situation discovered during inspection

- The local `MySQL80` Windows service is running and PHP has `pdo_mysql`
  enabled, but the local MySQL `root` account rejected passwordless login
  (`ERROR 1045 (28000): Access denied`), and no MySQL credentials are available
  in the environment.
- PHP's `pdo_sqlite` / `sqlite3` extensions are present as DLLs but commented
  out in the global `C:\php\php.ini`. They can be enabled per command with
  `php -d extension=pdo_sqlite -d extension=sqlite3 ...` without editing the
  global PHP configuration.
- Because the repository's existing `.env.example` already defaulted to
  `DB_CONNECTION=sqlite` (Laravel 13 default) and no database existed yet, the
  local `.env` uses the SQLite file fallback for verified local development.
  MySQL remains the documented shared database in `.env.example`, and the
  switch procedure is listed in Section 6.

---

## 2. Task 1 – PHP Fundamentals

**File:** `trekso_backend/php_practices/01_php_fundamentals.php`

| Requirement | How it is demonstrated |
| --- | --- |
| Variables and constants | `$employeeName`, `$employeeId`, `const COMPANY_NAME`, `define('SHIFT_START_HOUR', 7)` |
| Data types | String (route), Integer (seat), Float (ticket price), Boolean (trip active), Array (stops), NULL (driver notes), each printed with `gettype()` |
| Operators | Arithmetic (seat availability, revenue), comparison, logical, null coalescing |
| Conditional statements | `if / elseif / else` occupancy status classification |
| Loops | `for` (seat numbers), `while` (boarding countdown), `foreach` (route stops) |
| Basic error handling | `calculateOccupancyRate()` throws `InvalidArgumentException`; caller handles it with `try / catch / finally` for three test cases (valid, over capacity, zero capacity) |

**Validation:** `php -l` reported no syntax errors; script exited with code `0`.

**Actual output (trimmed):**

```text
1. Variables and constants
   Employee : Ravi Kumar (EMP-1042)
   Company  : Trekso Private Limited
   Shift    : 7:30 AM

3. Operators
   Arithmetic  : 40 - 27 = 13 available seats
   Revenue     : 27 seats x 249.50 = 6736.50
   Occupancy   : 67.5%
...
4. Conditional statements
   Occupancy status: Healthy occupancy
...
6. Basic error handling
   27/40 seats => 67.5%
   Check finished.
   Invalid input: Occupied seats cannot exceed bus capacity.
   Check finished.
   Invalid input: Bus capacity must be greater than zero.
   Check finished.

Task 1 completed successfully.
```

---

## 3. Task 2 – PHP Arrays and Functions

**File:** `trekso_backend/php_practices/02_arrays_and_functions.php`

| Requirement | How it is demonstrated |
| --- | --- |
| Indexed arrays | Employee name list with index output and `count()` |
| Associative arrays | Employee record (`employee_id`, `name`, `department`, `bus_number`, `seat_number`, `pickup_point`) |
| Multidimensional arrays | Route list containing stop lists (name + pickup time) |
| Array operations | `array_column`, `array_sum`, `max`, `min`, `in_array`, `usort`, `array_filter`, `array_merge`, `array_unique`, `array_values`, `array_map` |
| Functions and parameters | `calculateOccupancy()`, `formatEmployeeLabel()` with default parameter, `isSeatAvailable()` |
| Return values | Typed return values (`float`, `string`, `bool`, `array`, `?array`) |
| Variable scope | Local function parameter vs global variable demo; `static` counter; global left intact |
| Reusable functions | `buildRouteReport()` and `findBusiestRoute()` composed from smaller helpers |

**Validation:** `php -l` clean; script exited with code `0`.

**Actual output (trimmed):**

```text
4. Array operations
   array_column (occupied seats): 27, 30, 18
   array_sum (total passengers): 75
   max / min passengers: 30 / 18
   in_array (AP16CD5678): yes
   usort (busiest route first): Guntur to Hyderabad
   array_filter (routes with 30+ passengers): 1
   array_merge (fleet + new bus): AP16AB1234, AP16CD5678, AP16EF9012, AP16GH3456
   array_unique stops: Benz Circle, Gollapudi, Suryapet, Lakshmipuram, Nalgonda, Eluru, Rajahmundry
...
7. Reusable functions
   Vijayawada to Hyderabad             Bus AP16AB1234   Occupancy  67.5% | Seats left: 13
   Guntur to Hyderabad                 Bus AP16CD5678   Occupancy  93.8% | Seats left: 2
   Vijayawada to Visakhapatnam         Bus AP16EF9012   Occupancy  40.0% | Seats left: 27
   Busiest route: Guntur to Hyderabad (93.8%)

Task 2 completed successfully.
```

---

## 4. Task 3 – PHP OOP and Namespaces

**Files (separate class files, all namespaced):**

| File | Namespace / Class | Role |
| --- | --- | --- |
| `php_practices/src/Models/Employee.php` | `Trekso\Practice\Models\Employee` | Base class: constructor promotion, protected id/name/department, private salary, getters, `getProfile()`, static `getCreatedCount()` |
| `php_practices/src/Models/Driver.php` | `Trekso\Practice\Models\Driver` | Child class extending `Employee`; adds license/bus number, calls `parent::__construct()`, overrides `getDisplayName()`, reads protected `$department` |
| `php_practices/src/Services/BusRouteService.php` | `Trekso\Practice\Services\BusRouteService` | Imports `Employee` and `Driver` via `use`, assigns employees to routes, finds the driver via `instanceof`, builds a manifest |
| `php_practices/03_oop_demo.php` | Demo script | Requires the class files, imports classes with `use`, creates objects and executes methods |

**Concepts covered:** classes and objects, properties and methods, constructors,
`public` / `protected` / `private` access modifiers, basic inheritance and
method overriding, namespaces, the `use` keyword, and separate class files.

The practice classes are isolated under `php_practices/` and do not duplicate
or replace the existing Laravel models.

**Validation:** `php -l` clean for all four files; script exited with code `0`.

**Actual output (trimmed):**

```text
1. Classes and objects
   Ravi Kumar (EMP-1042) | Engineering
   Priya Sharma (EMP-2087) | Finance
   Suresh Reddy (EMP-3001) - Driver of bus AP16AB1234
...
4. Inheritance
   Driver is an Employee? yes
...
5. Namespaces and services
   Employee class : Trekso\Practice\Models\Employee
   Driver class   : Trekso\Practice\Models\Driver
   Service class  : Trekso\Practice\Services\BusRouteService
   Route          : Vijayawada to Hyderabad
   Assigned driver: Suresh Reddy (EMP-3001) - Driver of bus AP16AB1234
   Manifest:
     - Suresh Reddy (EMP-3001) - Driver of bus AP16AB1234
     - Ravi Kumar (EMP-1042)
     - Priya Sharma (EMP-2087)

   Static counter (objects created): 3

Task 3 completed successfully.
```

A short usage guide is also available at
`trekso_backend/php_practices/README.md`.

---

## 5. Task 4 – Composer and Laravel Project Structure

### Tool versions (actual)

```text
PHP 8.6.0 (cli) (built: Nov 18 2026 00:59:12) (ZTS Visual C++ 2026 x64)
Composer version 2.11.4 2026-12-09 16:36:26
Laravel Framework 13.46.0
```

### Composer commands executed

| Command | Result |
| --- | --- |
| `composer --version` | Composer 2.11.4 |
| `php --version` | PHP 8.6.0 |
| `php artisan --version` | Laravel Framework 13.46.0 |
| `composer install --no-interaction` | Installed all 111 locked packages (0 updates, 0 removals) from `composer.lock` |
| `composer validate --no-check-publish` | `./composer.json is valid` |
| `composer dump-autoload --no-interaction` | Generated optimized autoload files containing 7099 classes |
| Autoload check | `App\Models\User` resolves via PSR-4; Laravel version 13.46.0 reported |

- `composer.json` and `composer.lock` were **not modified**; `composer update`
  was **not** run.
- `vendor/` is ignored by `trekso_backend/.gitignore` and is not staged.
- Laravel Boost (suggested by the repository `AGENTS.md`) was intentionally not
  installed because Day 05 forbids introducing unnecessary dependencies or
  changing existing dependency versions.

### Laravel directory purposes (existing project)

| Path | Purpose |
| --- | --- |
| `public/index.php` | HTTP entry point: loads Composer autoloader, boots `bootstrap/app.php`, sends the captured request to the HTTP kernel |
| `bootstrap/app.php` | Application configuration: registers web, API and console routes, the `/up` health route, middleware and exception rendering |
| `bootstrap/providers.php` | Lists service providers (`AppServiceProvider`) |
| `routes/api.php` | Stateless API routes, automatically mounted under `/api`; contains the existing `GET /api/health` and sanctum-protected `/api/user` |
| `routes/web.php` | Browser routes (welcome page) |
| `app/Http/Controllers/` | HTTP controllers; currently only the base `Controller.php`. Health uses a route closure for now |
| `app/Models/` | Eloquent models; currently the default `User` model only |
| `app/Providers/` | Service provider registration/bootstrapping (`AppServiceProvider`) |
| `config/` | Framework configuration files: `app.php`, `database.php`, `auth.php`, `sanctum.php`, `session.php`, `cache.php`, etc. All read values through `env()` |
| `database/migrations/` | Database schema migrations (users, cache, jobs, personal access tokens) |
| `database/factories/`, `database/seeders/` | Model factories and seeders |
| `resources/views/` | Blade templates (welcome page) |
| `storage/` | Compiled views, logs, cache and framework runtime files |
| `tests/` | PHPUnit `Unit` and `Feature` tests |
| `vendor/` | Composer-installed dependencies (gitignored) |
| `.env` / `.env.example` | Local environment values / safe committed template |

There is no dedicated `app/Http/Middleware/` or `app/Services/` directory yet;
framework middleware comes from Laravel and future business services can be
placed in `app/Services` following the same pattern as the practice
`BusRouteService`.

---

## 6. Laravel Request Lifecycle

The flow below reflects this project's actual files.

1. **Client sends an HTTP request** – for example the Flutter app calls
   `GET http://127.0.0.1:8000/api/health` (or `http://10.0.2.2:8000/api/health`
   from an Android emulator).
2. **Public entry point** – the web server (or `php artisan serve`) routes the
   request to `public/index.php`. It loads `vendor/autoload.php`, checks for
   maintenance mode, and requires `bootstrap/app.php`.
3. **Application bootstrap** – Laravel creates the application instance and
   service container, loads configuration from `config/*` (values hydrated from
   `.env`), registers service providers and bootstraps the HTTP kernel.
4. **Middleware** – global middleware runs (e.g. CORS handling, trimming input,
   proxy trust). The router matches the request to the `api` middleware group
   configured in `bootstrap/app.php`; API routes are stateless and do not start
   a session. `/api/user` additionally requires `auth:sanctum`.
5. **Routing** – the router identifies the matching route from `routes/api.php`
   (automatically prefixed with `/api`). For `/api/health`, the route closure
   registered at `routes/api.php:11` is selected.
6. **Controller or route callback executes** – for `/api/health` the closure
   runs directly and builds the JSON payload. For future endpoints, the route
   will point to a controller method (extending `app/Http/Controllers/Controller`)
   that may use service classes and Eloquent models.
7. **Response preparation** – `response()->json([...])` creates an HTTP response
   with status `200`, `Content-Type: application/json` and CORS headers.
8. **Response returns to the client** – the kernel sends headers and body back
   through the web server to the Flutter app, which parses the JSON.

### Roles of the layers

| Layer | Role | Where it lives here |
| --- | --- | --- |
| **Routes** | Map HTTP method + URI to a callback or controller action and attach middleware | `routes/api.php`, `routes/web.php`, registered in `bootstrap/app.php` |
| **Middleware** | Inspect/filter requests and responses (CORS, authentication, trimming, etc.) | Laravel's default stack plus route middleware such as `auth:sanctum` |
| **Controllers** | Coordinate request handling for endpoint groups, returning responses | `app/Http/Controllers/` (base `Controller`; health currently a closure) |
| **Models** | Represent database tables and domain records via Eloquent | `app/Models/User.php` (future bus/employee models come in later tasks) |
| **Services** | Reusable business logic kept out of controllers | No production service yet; pattern demonstrated by `php_practices/src/Services/BusRouteService.php` |
| **HTTP Requests** | Capture incoming method, URI, headers, query and body; future validation can use FormRequest classes | `Illuminate\Http\Request`, captured in `public/index.php` and passed to `handleRequest()` |
| **HTTP Responses** | Carry status code, headers and body back to the client | `response()->json(...)` in the health route |

---

## 7. Task 5 – Environment Configuration and Git Security

> **Update (17 December 2026):** The local `.env` and `.env.example` were
> subsequently switched to MySQL (`DB_CONNECTION=mysql`, database
> `trekso_emp_bus_management`, empty password placeholder in `.env.example`).
> The SQLite configuration and verification details below are retained as a
> historical record of the original Day 05 setup. No credentials are included
> in tracked files.

### Local `.env` (created locally, never committed)

Created by copying `.env.example` and generating a fresh application key with
`php artisan key:generate --force`. No existing `.env` or encrypted data/sessions
existed before Day 05, so generating the key could not invalidate prior data.

Safe summary (secrets redacted):

```text
APP_NAME="Trekso Employee Bus Management"
APP_ENV=local
APP_DEBUG=true
APP_URL=http://localhost:8000
APP_KEY=base64:*** (generated, hidden)
DB_CONNECTION=sqlite
SESSION_DRIVER=database
QUEUE_CONNECTION=database
CACHE_STORE=database
```

### `.env.example` (safe template, tracked)

- Updated `APP_NAME` to `"Trekso Employee Bus Management"`.
- Keeps `APP_KEY=` empty (no secret).
- Keeps local zero-config `DB_CONNECTION=sqlite`.
- Documents the shared MySQL settings as safe placeholders:

```dotenv
# DB_CONNECTION=mysql
# DB_HOST=127.0.0.1
# DB_PORT=3306
# DB_DATABASE=trekso_bus_management
# DB_USERNAME=trekso_app
# DB_PASSWORD=
```

No passwords, API keys, tokens or credentials are present in `.env.example` or
in this report.

### Database verification

- `php -d extension=pdo_sqlite -d extension=sqlite3 artisan migrate --force`
  created the migration table and ran all 4 migrations successfully:
  `users`, `cache`, `jobs` and `personal_access_tokens` tables.
- `php -d extension=pdo_sqlite -d extension=sqlite3 artisan db:show` reported:
  SQLite 3.54.1, connection `sqlite`, database
  `trekso_backend/database/database.sqlite`, 10 tables.
- `migrate:status` showed all 4 migrations as `Ran`.
- The local SQLite file is ignored by `trekso_backend/database/.gitignore`
  (`*.sqlite*`).

**To switch to MySQL later** (when credentials are available):

1. In `.env`, set `DB_CONNECTION=mysql`, `DB_HOST=127.0.0.1`, `DB_PORT=3306`,
   `DB_DATABASE=trekso_bus_management`, `DB_USERNAME=<user>` and
   `DB_PASSWORD=<secret>`.
2. Run `php artisan migrate`.
3. Keep `.env` out of Git.

**Pending:** MySQL connectivity itself could not be verified because the local
`MySQL80` root login was denied and credentials were unavailable. `pdo_mysql`
is enabled in PHP, so once valid credentials are supplied the switch above is
the only step required. Health-check and Flutter integration do not depend on
the database connection.

### Git security checks

| Check | Result |
| --- | --- |
| `git check-ignore -v trekso_backend/.env` | Ignored by `trekso_backend/.gitignore:3:.env` |
| `git check-ignore -v trekso_backend/database/database.sqlite` | Ignored by `trekso_backend/database/.gitignore:1:*.sqlite*` |
| `git check-ignore -v trekso_backend/vendor/autoload.php` | Ignored by `trekso_backend/.gitignore:23:/vendor` |
| `git check-ignore -v trekso_employee_app/build/web/index.html` | Ignored by `trekso_employee_app/.gitignore:33:/build/` |
| `.env` tracked by Git? | No (`git ls-files` reports no match) |
| `.env.example` secrets? | None |

The Flutter `.gitignore` also excludes `.env`, `.env.*` (except
`.env.example`), keystores, signing keys and other credential files.

---

## 8. Frontend–Backend Integration (Removed — Out of Scope)

> **Removed during scope review.** The Flutter API client, model, status card,
> tests and verification script described in this section no longer exist. The
> Laravel health endpoint itself remains available and is covered by backend
> tests. This section is retained only as a historical record of the Day 05
> implementation before the scope correction.

### Architecture

```text
Flutter UI (HomeScreen)
  └── BackendStatusCard (lib/widgets/backend_status_card.dart)
        ├── ApiService (lib/services/api_service.dart)
        │     ├── GET {baseUrl}/api/health
        │     ├── 8s timeout, HTTP status checks, JSON validation
        │     └── ApiHealth model (lib/models/api_health.dart)
        └── ApiConfig (lib/utils/api_config.dart)
              ├── --dart-define=API_BASE_URL override
              └── platform-aware development defaults
```

### API base URL configuration (`lib/utils/api_config.dart`)

Resolution order:

1. `--dart-define=API_BASE_URL=<url>` if provided (physical devices, staging,
   custom hosts).
2. Platform-aware local development default:
   - Android emulator: `http://10.0.2.2:8000` (host machine loopback alias)
   - Web, iOS simulator, Windows/Linux/macOS desktop: `http://127.0.0.1:8000`

This avoids hardcoding `localhost`, which would fail inside the Android
emulator.

Examples:

```sh
# Android emulator: default 10.0.2.2 works, backend must listen on host
php artisan serve --host=0.0.0.0 --port=8000

# Physical phone on the same Wi-Fi (use the PC's LAN IP)
php artisan serve --host=0.0.0.0 --port=8000
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000
```

Android manifest changes:

- `android/app/src/main/AndroidManifest.xml`: added `INTERNET` permission so
  release builds can call the API.
- `android/app/src/debug/AndroidManifest.xml`: allows cleartext HTTP for the
  local development server only. Release builds should use HTTPS.

### Endpoint

- **Method:** `GET`
- **Path:** `/api/health`
- **Full URL (local desktop/web):** `http://127.0.0.1:8000/api/health`
- **Request header:** `Accept: application/json`
- **Reused existing endpoint** from `trekso_backend/routes/api.php`; no new
  endpoint or fake/mock API was created.

### Error handling

| Situation | Behaviour |
| --- | --- |
| Timeout after 8 seconds | `ApiException`: "The backend did not respond in time. Please try again." |
| Connection refused / unreachable host | `ApiException`: "Could not connect to the Trekso backend. Check that the Laravel server is running and that the API URL is reachable." |
| HTTP 5xx | `ApiException` with `statusCode`: "The backend reported a server error (HTTP 500)." |
| HTTP 4xx | `ApiException` with `statusCode`: "The backend returned an unexpected response (HTTP 404)." |
| Malformed JSON | `ApiException`: "The backend returned malformed JSON." |
| Unexpected JSON shape / missing fields | `ApiException`: "The backend returned an unexpected response format." / "Unexpected health check response format." |
| Non-success `status` in JSON | Widget displays an error state with the reported status |

### UI integration

- New `BackendStatusCard` added to `HomeScreen` under a "Backend Connection"
  heading, above the existing "Bus Overview" section.
- Idle state: "Not checked yet" with a **Check Connection** button.
- Loading state: disabled button with progress indicator.
- Success state: "Backend connected" plus the API `message` and `application`.
- Error state: "Backend unavailable" plus the human-readable error and a
  **Retry** button.
- The card performs an explicit check on user action so mounting the Home
  screen (including in widget tests) never triggers unexpected network traffic.
- All existing Home UI sections, navigation and tests are preserved.

### Actual live response

Captured from the running Laravel server (`php artisan serve --host=127.0.0.1 --port=8000`):

```http
HTTP/1.1 200 OK
Connection: close
X-Powered-By: PHP/8.6.0
Cache-Control: no-cache, private
Content-Type: application/json
Access-Control-Allow-Origin: *

{"status":"success","message":"Trekso Employee Bus Management API is running","application":"Trekso Backend"}
```

### Actual frontend service connectivity check

Executed with the exact `ApiService` class used by the Flutter app via
`trekso_employee_app/tool/verify_backend_connection.dart`:

```text
$ dart run tool/verify_backend_connection.dart http://127.0.0.1:8000
Request : GET http://127.0.0.1:8000/api/health
Result  : HTTP 200 OK (valid JSON)
status  : success
message : Trekso Employee Bus Management API is running
app     : Trekso Backend
healthy : true
(exit code 0)
```

Unreachable backend check:

```text
$ dart run tool/verify_backend_connection.dart http://127.0.0.1:8999
Health check failed: Could not connect to the Trekso backend. Check that the Laravel server is running and that the API URL is reachable.
(exit code 1)
```

**Connectivity status:** Verified — the Flutter app's API service successfully
reached the real Laravel health endpoint over HTTP and received the expected
JSON response; connection failure is handled gracefully.

---

## 9. Testing and Validation Results

All checks below were actually executed on 16 December 2026.

### Backend

| Check | Command | Result |
| --- | --- | --- |
| PHP syntax (practices) | `php -l` on 6 files | No syntax errors |
| Practice scripts | `php php_practices/01..03_*.php` | All exited `0` with expected output |
| Composer install | `composer install --no-interaction` | 111 packages installed from lock, 0 updates |
| Composer validation | `composer validate --no-check-publish` | Valid |
| Autoload dump | `composer dump-autoload --no-interaction` | Optimized autoload generated, 7099 classes |
| Laravel version | `php artisan --version` | Laravel Framework 13.46.0 |
| Route listing | `php artisan route:list` | 7 routes listed, including `GET|HEAD api/health` and `GET|HEAD up` |
| Database migration | `php -d extension=pdo_sqlite -d extension=sqlite3 artisan migrate --force` | 4 migrations ran successfully |
| Database inspection | `... artisan db:show` / `migrate:status` | SQLite 3.54.1, 10 tables, all migrations `Ran` |
| Automated tests | `php artisan test` | **4 passed, 0 failed, 10 assertions** (2 existing + 2 new health tests) |
| Live health check | `curl.exe -s -i http://127.0.0.1:8000/api/health` | HTTP 200, JSON response as shown above |
| Framework health route | `curl.exe http://127.0.0.1:8000/up` | HTTP 200 |

### Frontend (historical results — before scope cleanup)

> These results were recorded while the Flutter integration existed. After the
> cleanup, the integration files and `http` dependency were removed; current
> Flutter validation is in Section 13.

| Check | Command | Result |
| --- | --- | --- |
| Dependency addition | `flutter pub add http` | Added `http 1.7.0` (plus transitive packages) |
| Static analysis | `flutter analyze lib test tool` | **No issues found** |
| Full test suite | `flutter test` | **20 passed, 0 failed** (6 existing Day-04 tests + 14 new Day-05 tests) |
| Release build | `flutter build web --release` | **Built `build/web` successfully** |
| Live API connectivity | `dart run tool/verify_backend_connection.dart http://127.0.0.1:8000` | HTTP 200, expected payload, exit `0` |
| Failure handling | Same script against `http://127.0.0.1:8999` | Friendly error, exit `1` |

New Flutter tests:

- `test/api_health_test.dart` (3 tests): JSON parsing, health flag, invalid
  payload handling.
- `test/api_service_test.dart` (8 tests): request URL/header, success parsing,
  HTTP 500, HTTP 404, malformed JSON, unexpected shape, missing fields,
  connection failure, timeout.
- `test/backend_status_card_test.dart` (3 tests): idle → connected flow,
  connection failure → retry success, HTTP 500 error display.

Existing Day-04 regression tests remain green, including login, navigation,
profile/logout, counter, seat selection and narrow-viewport overflow checks.

### Notes / limitations of validation

- No Android/iOS emulator or physical device was attached in this environment
  (`flutter devices` showed Windows desktop, Chrome and Edge only), so a manual
  on-device UI tap-through was not performed. The app was validated with widget
  tests, static analysis, a full web release build, and live HTTP calls from the
  same Dart API service. The Android emulator URL (`10.0.2.2`) and manifest
  permissions/cleartext config are in place for device runs.
- MySQL connectivity remains unverified due to unavailable local credentials
  (see Section 7).
- No screenshots were captured for this report; none are fabricated.

---

## 10. Files Added / Modified

### Added — retained (Day 05 backend and documentation)

| Path | Purpose |
| --- | --- |
| `trekso_backend/php_practices/01_php_fundamentals.php` | Task 1 fundamentals practice |
| `trekso_backend/php_practices/02_arrays_and_functions.php` | Task 2 arrays and functions practice |
| `trekso_backend/php_practices/03_oop_demo.php` | Task 3 OOP/namespace demo |
| `trekso_backend/php_practices/src/Models/Employee.php` | Namespaced Employee class |
| `trekso_backend/php_practices/src/Models/Driver.php` | Namespaced Driver class extending Employee |
| `trekso_backend/php_practices/src/Services/BusRouteService.php` | Namespaced route service demo |
| `trekso_backend/php_practices/README.md` | Practice folder usage guide |
| `trekso_backend/tests/Feature/HealthCheckTest.php` | Feature tests for `/api/health` payload and no-secret exposure |
| `docs/Day-05-Report.md` | This report |

### Added — removed during scope review (Flutter integration)

| Path | Reason |
| --- | --- |
| `trekso_employee_app/lib/utils/api_config.dart` | Platform-aware API base URL (integration only) |
| `trekso_employee_app/lib/models/api_health.dart` | Health response model (integration only) |
| `trekso_employee_app/lib/services/api_service.dart` | HTTP client for health endpoint (integration only) |
| `trekso_employee_app/lib/widgets/backend_status_card.dart` | Backend Connection card (integration only) |
| `trekso_employee_app/test/api_health_test.dart` | Model tests (integration only) |
| `trekso_employee_app/test/api_service_test.dart` | Service tests (integration only) |
| `trekso_employee_app/test/backend_status_card_test.dart` | Widget integration tests (integration only) |
| `trekso_employee_app/tool/verify_backend_connection.dart` | Connectivity verification script (not required by task sheet) |

### Modified — retained

| Path | Change |
| --- | --- |
| `trekso_backend/.env.example` | Trekso app name; documented safe MySQL placeholders alongside local SQLite default |
| `README.md` | Added Day 05 section pointing to this report (updated to backend-only scope) |

### Reverted to HEAD during scope review

| Path | Reason |
| --- | --- |
| `trekso_employee_app/pubspec.yaml` | `http: ^1.7.0` dependency removed |
| `trekso_employee_app/pubspec.lock` | Lockfile restored (no diff from HEAD) |
| `trekso_employee_app/lib/screens/home_screen.dart` | "Backend Connection" section removed; Day-04 UI restored |
| `trekso_employee_app/android/app/src/main/AndroidManifest.xml` | Integration-only `INTERNET` permission removed |
| `trekso_employee_app/android/app/src/debug/AndroidManifest.xml` | Integration-only cleartext HTTP config removed |

### Local only (ignored, not committed)

- `trekso_backend/.env` — local environment with generated `APP_KEY` (secret)
- `trekso_backend/database/database.sqlite` — local SQLite database
- `trekso_backend/vendor/` — Composer dependencies
- `trekso_employee_app/build/` — Flutter build output

The 7 generated platform plugin-registrant files under
`trekso_employee_app/{linux,macos,windows}/` still show line-ending-only
changes from earlier Flutter tooling and were left untouched.

---

## 11. Git Status Summary

- Branch: `main`, tracking `origin/main` at `f481fcb` (no new commits created).
- No reset, force-push, rebase or history rewrite performed.
- `.env`, SQLite database, `vendor/` and `build/` verified ignored.
- Day 05 changes are committed separately after review; `.env`, the SQLite
  database, `vendor/` and `build/` remain untracked and ignored.

---

## 12. Pending Work / Recommendations

1. **MySQL verification** – supply local MySQL credentials and switch `.env` to
   MySQL if the team wants the shared MySQL instance used locally; run
   `php artisan migrate` and confirm `php artisan db:show`.
2. **Flutter integration** – not part of the official Day 05 scope; no frontend
   API work remains. The Flutter app is back to its Day-04 state.
3. **Commit/push** – awaiting approval; do not commit `.env` or local database
   files.
4. **Laravel Boost** – the repository `AGENTS.md` suggests installing
   `laravel/boost`; skipped to respect the Day-05 rule against unnecessary
   dependency changes. Can be added later if the team wants it.

---

## 13. Post-Review Scope Cleanup (16 December 2026)

After reviewing the work against the official Day 05 task sheet, the Flutter
API integration was identified as beyond the required scope and removed.

### Removed

| Item | Detail |
| --- | --- |
| Flutter API client | `lib/services/api_service.dart` deleted |
| Health model | `lib/models/api_health.dart` deleted |
| API configuration | `lib/utils/api_config.dart` deleted |
| Home screen card | `lib/widgets/backend_status_card.dart` deleted; Home restored to HEAD |
| Flutter integration tests | `test/api_health_test.dart`, `test/api_service_test.dart`, `test/backend_status_card_test.dart` deleted |
| Connectivity script | `tool/verify_backend_connection.dart` deleted |
| Dependency | `http: ^1.7.0` removed; `pubspec.yaml` and `pubspec.lock` match HEAD |
| Android config | Integration-only `INTERNET` permission and debug cleartext config reverted |

### Preserved

- PHP practice programs and OOP/namespace class files.
- Laravel `/api/health` endpoint and `tests/Feature/HealthCheckTest.php`.
- Composer configuration and installed dependencies (no `composer.json`/lock changes).
- `.env.example`, local `.env`, SQLite database and migration work.
- Git security protections (`.env`, SQLite, `vendor/`, `build/` remain ignored).
- This report and the README Day 05 section.

### Post-cleanup validation (actual)

| Check | Command | Result |
| --- | --- | --- |
| PHP syntax | `php -l` on all 6 practice files | No syntax errors |
| Practice scripts | `php php_practices/01..03_*.php` | All exited `0`; Tasks 1–3 completed |
| Composer validation | `composer validate --no-check-publish` | `./composer.json is valid` |
| Route verification | `php artisan route:list` | 7 routes, including `GET|HEAD api/health` |
| Laravel tests | `php artisan test` | **4 passed, 0 failed, 10 assertions** |
| Flutter analysis | `flutter analyze lib test` | **No issues found** |
| Flutter tests | `flutter test` | **6 passed, 0 failed** (Day-04 baseline) |
| Integration references | Search for `ApiService`, `ApiHealth`, `ApiConfig`, `BackendStatusCard`, `package:http` | None found |
| Dependency check | `pubspec.yaml` / `pubspec.lock` | `http` and its transitive packages absent; both files match HEAD |

The Flutter app is back to its Day-04 state with all existing screens,
navigation, widgets, dashboard content and tests intact.
