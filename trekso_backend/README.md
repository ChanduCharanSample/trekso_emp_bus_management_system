# Trekso Employee Bus Management System - Backend

Laravel 13.46 / PHP 8.6 backend for the Trekso Employee Bus Management System.
Database: MySQL (`trekso_employee_bus_management`) | API version: `v1` | Authentication: Laravel Sanctum.

## Day 09 - Authentication and Role-Based Access Control

### Sanctum Configuration

- `laravel/sanctum` `^4.0` (v4.5.0) was already installed; no additional package was required.
- The `personal_access_tokens` migration already exists and the table is present in MySQL.
- `App\Models\User` now uses `Laravel\Sanctum\HasApiTokens` while preserving its existing traits, fillable/hidden attributes and relationships.
- Sanctum uses the default bearer-token flow. No stateful SPA or cookie configuration changes were required.
- Tokens are sent as `Authorization: Bearer <token>`. Sanctum stores only a hash of each token; the plaintext token is returned once by login.
- `.env` remains excluded by `.gitignore`. No credentials, tokens or `.env` values are committed.

### Development Test Accounts

The idempotent `Database\Seeders\Day09TestAccountSeeder` creates synthetic local development accounts and skips execution in the `production` environment. All three accounts use the synthetic development password `Trekso@Day09` (stored as a Laravel hash; never use this password in production).

| Name | Email | Role |
|---|---|---|
| Rahul Kumar | `rahul@example.com` | Employee |
| Arjun Kumar | `arjun@example.com` | Driver |
| Admin User | `admin@example.com` | Admin |

Run the seeder on an existing development database:

```bash
php artisan db:seed --class=Day09TestAccountSeeder --force
```

Running `php artisan db:seed` also runs this seeder through `DatabaseSeeder`. Existing Day 07 sample users, employee profiles, driver profiles and other records are not modified or deleted.

### Authentication Overview

All responses use the existing API envelope: successful responses contain `success`, `message` and `data`; errors contain `success`, `message`, `errors` and `data`.

#### Login

`POST /api/v1/login` (public)

Request:

```json
{
  "email": "rahul@example.com",
  "password": "Trekso@Day09"
}
```

Validation:

- `email`: required, valid email format, maximum 150 characters.
- `password`: required, maximum 255 characters.

Responses:

- `200 OK`: returns safe user details, assigned roles, Sanctum bearer token and `token_type: "Bearer"`.
- `401 Unauthorized`: invalid password or non-existent email (`Invalid email or password.`).
- `422 Unprocessable Entity`: validation failure with field errors.

Example success response:

```json
{
  "success": true,
  "message": "Login successful.",
  "data": {
    "user": {
      "id": 10,
      "name": "Rahul Kumar",
      "email": "rahul@example.com",
      "phone": "+91-9000000901",
      "status": "Active",
      "roles": [
        { "id": 2, "name": "Employee" }
      ]
    },
    "access_token": "generated_token",
    "token_type": "Bearer"
  }
}
```

#### Logout

`POST /api/v1/logout` - requires `Authorization: Bearer <token>` and `auth:sanctum`.

Revokes the current access token and returns:

```json
{
  "success": true,
  "message": "Logout successful.",
  "data": null
}
```

The revoked token is rejected with `401 Unauthorized` on subsequent protected requests.

#### Profile

`GET /api/v1/profile` - requires `Authorization: Bearer <token>` and `auth:sanctum`.

Returns the authenticated user's safe details and database-assigned roles under `data`. Passwords and password hashes are never returned. Missing or invalid tokens return `401 Unauthorized`.

#### Bearer Token Usage

```http
GET /api/v1/profile HTTP/1.1
Host: 127.0.0.1:8000
Accept: application/json
Authorization: Bearer <access_token>
```

### Roles and Protected Endpoints

Roles are stored in the existing `roles` and `user_roles` tables (`Admin`, `Employee`, `Driver`) through the existing `User::roles()` / `Role::users()` many-to-many relationships. `App\Http\Middleware\RoleMiddleware` is registered with the `role` alias in `bootstrap/app.php`.

- Role names are matched case-insensitively against roles loaded from the database.
- Multiple roles can be accepted with `role:employee,driver`.
- No token or an invalid token returns `401`.
- A valid token with the wrong role or no assigned role returns `403 Forbidden.`
- Role headers or request parameters supplied by the frontend are ignored.

| Endpoint | Method | Middleware | Access |
|---|---|---|---|
| `/api/v1/login` | `POST` | Public | Any user with valid credentials |
| `/api/v1/profile` | `GET` | `auth:sanctum` | Any authenticated user |
| `/api/v1/logout` | `POST` | `auth:sanctum` | Any authenticated user |
| `/api/v1/employee/dashboard` | `GET` | `auth:sanctum`, `role:employee` | Employee |
| `/api/v1/driver/dashboard` | `GET` | `auth:sanctum`, `role:driver` | Driver |
| `/api/v1/admin/dashboard` | `GET` | `auth:sanctum`, `role:admin` | Admin |
| `/api/v1/admin/employees` | `GET` | `auth:sanctum`, `role:admin` | Admin |
| `/api/v1/admin/buses` | `GET` | `auth:sanctum`, `role:admin` | Admin |
| `/api/v1/admin/trips` | `GET` | `auth:sanctum`, `role:admin` | Admin |

Existing Day 08 public endpoints were preserved for backwards compatibility: `GET /api/v1/employees`, `GET /api/v1/employees/{id}`, `POST /api/v1/employees`, `GET /api/v1/buses`, `GET /api/v1/buses/{id}` and `GET /api/v1/trips`. Existing `GET /api/health` and Sanctum-protected `GET /api/user` are also preserved.

### Postman Collection

- File: `docs/postman/Employee_Bus_Management_Auth_RBAC.json` (repository root `docs/postman/` directory).
- Name: `Employee Bus Management System - Authentication & RBAC`.
- Format: Postman Collection v2.1.

Import the JSON file into Postman. The collection defines `base_url` (`http://127.0.0.1:8000/api/v1`), `employee_token`, `driver_token` and `admin_token`. If you use a Postman environment, define the same variable keys there. Successful login requests 1-3 automatically save their bearer tokens into the collection variables (and the active environment when one exists).

The collection contains the 17 required Day 09 scenarios plus 3 additional admin listing checks. Run the requests in order: logout (request 16) revokes `employee_token`, and request 17 verifies that the revoked token returns `401`. Log in again before rerunning the employee flow. No real credentials or tokens are stored in the collection; only synthetic development account details are used.

### Development and Testing

```bash
cd trekso_backend
composer install
# Configure MySQL in .env (never commit .env)
php artisan key:generate
php artisan migrate --seed
php artisan serve
```

Run automated tests:

```bash
php artisan test
```

The PHPUnit configuration uses SQLite `:memory:` with `RefreshDatabase` for isolated tests; the local PHP runtime must have `pdo_sqlite` enabled. If the local `.env` has a malformed application key, provide a temporary process-level `APP_KEY` for the test command without editing `.env`.

Manual login example (development synthetic account only):

```bash
curl -X POST http://127.0.0.1:8000/api/v1/login \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -d '{"email":"rahul@example.com","password":"Trekso@Day09"}'
```

Use the returned `access_token` as `Authorization: Bearer <token>` for protected endpoints. Do not log tokens or passwords.

### Day 09 Technical Implementation Summary

- **Token support:** Added `HasApiTokens` to `app/Models/User.php`.
- **Authentication:** Added `app/Http/Controllers/Api/V1/AuthController.php` with `login()`, `logout()` and `profile()`; credentials are verified with `Hash::check()`, tokens are issued with `createToken()`, and logout deletes the current `PersonalAccessToken`.
- **Role enforcement:** Added `app/Http/Middleware/RoleMiddleware.php` and registered the `role` alias in `bootstrap/app.php`; roles come exclusively from `user_roles`.
- **Role endpoints:** Added `app/Http/Controllers/Api/V1/DashboardController.php` and protected employee, driver and admin routes in `routes/api.php`; admin listing routes reuse the existing `EmployeeController`, `BusController` and `TripController`.
- **Test accounts:** Added `database/seeders/Day09TestAccountSeeder.php` using `Hash::make()` and idempotent `firstOrCreate()` calls, and registered it in `DatabaseSeeder`.
- **Tests:** Added `tests/Feature/Api/V1/AuthApiTest.php` and `tests/Feature/Api/V1/RbacApiTest.php`; the full suite covers login, validation, logout/revocation, profile auth, role access, role spoofing and role-less users.
- **Postman:** Added `docs/postman/Employee_Bus_Management_Auth_RBAC.json` with token-saving login scripts and 401/403/422 assertions.
- **Security:** Passwords are hashed and hidden; API payloads never expose password hashes; invalid/revoked tokens return `401`; missing roles and wrong roles return `403`; consistent error envelopes prevent SQL/stack-trace leakage.

### Related Documentation

- Day 08 implementation report: `../docs/Day_08_Implementation_Report.md`
- Day 08 API v1 Postman collection: `../docs/postman/Employee_Bus_Management_API_V1.postman_collection.json`

---

<p align="center"><a href="https://laravel.com" target="_blank"><img src="https://raw.githubusercontent.com/laravel/art/master/logo-lockup/5%20SVG/2%20CMYK/1%20Full%20Color/laravel-logolockup-cmyk-red.svg" width="400" alt="Laravel Logo"></a></p>

<p align="center">
<a href="https://github.com/laravel/framework/actions"><img src="https://github.com/laravel/framework/workflows/tests/badge.svg" alt="Build Status"></a>
<a href="https://packagist.org/packages/laravel/framework"><img src="https://img.shields.io/packagist/dt/laravel/framework" alt="Total Downloads"></a>
<a href="https://packagist.org/packages/laravel/framework"><img src="https://img.shields.io/packagist/v/laravel/framework" alt="Latest Stable Version"></a>
<a href="https://packagist.org/packages/laravel/framework"><img src="https://img.shields.io/packagist/l/laravel/framework" alt="License"></a>
</p>

## About Laravel

Laravel is a web application framework with expressive, elegant syntax. We believe development must be an enjoyable and creative experience to be truly fulfilling. Laravel takes the pain out of development by easing common tasks used in many web projects, such as:

- [Simple, fast routing engine](https://laravel.com/docs/routing).
- [Powerful dependency injection container](https://laravel.com/docs/container).
- Multiple back-ends for [session](https://laravel.com/docs/session) and [cache](https://laravel.com/docs/cache) storage.
- Expressive, intuitive [database ORM](https://laravel.com/docs/eloquent).
- Database agnostic [schema migrations](https://laravel.com/docs/migrations).
- [Robust background job processing](https://laravel.com/docs/queues).
- [Real-time event broadcasting](https://laravel.com/docs/broadcasting).

Laravel is accessible, powerful, and provides tools required for large, robust applications.

## Learning Laravel

Laravel has the most extensive and thorough [documentation](https://laravel.com/docs) and video tutorial library of all modern web application frameworks, making it a breeze to get started with the framework.

In addition, [Laracasts](https://laracasts.com) contains thousands of video tutorials on a range of topics including Laravel, modern PHP, unit testing, and JavaScript. Boost your skills by digging into our comprehensive video library.

You can also watch bite-sized lessons with real-world projects on [Laravel Learn](https://laravel.com/learn), where you will be guided through building a Laravel application from scratch while learning PHP fundamentals.

## Agentic Development

Laravel's predictable structure and conventions make it ideal for AI coding agents like Claude Code, Cursor, and GitHub Copilot. Install [Laravel Boost](https://laravel.com/docs/ai) to supercharge your AI workflow:

```bash
composer require laravel/boost --dev

php artisan boost:install
```

Boost provides your agent 15+ tools and skills that help agents build Laravel applications while following best practices.

## Contributing

Thank you for considering contributing to the Laravel framework! The contribution guide can be found in the [Laravel documentation](https://laravel.com/docs/contributions).

## Code of Conduct

In order to ensure that the Laravel community is welcoming to all, please review and abide by the [Code of Conduct](https://laravel.com/docs/contributions#code-of-conduct).

## Security Vulnerabilities

If you discover a security vulnerability within Laravel, please send an e-mail to Taylor Otwell via [taylor@laravel.com](mailto:taylor@laravel.com). All security vulnerabilities will be promptly addressed.

## License

The Laravel framework is open-sourced software licensed under the [MIT license](https://opensource.org/licenses/MIT).
