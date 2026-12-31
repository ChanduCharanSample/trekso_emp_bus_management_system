# Trekso Employee Bus Management System – Dart Practices

## Day 03 – Dart Fundamentals

### Objective
To learn Dart programming fundamentals and apply them to the Employee Bus Management System through practical exercises.

### Topics Covered
1. Dart Basics
2. Variables and Data Types
3. Operators and Conditional Statements
4. Functions
5. Collections – List, Set and Map
6. Null Safety
7. Asynchronous Programming – Future, async, await and try-catch
8. Mini Bus Management Console Application

### Project Structure

```text
dart_practices/
│── day03_basics.dart
│── variables.dart
│── seat_availability.dart
│── functions.dart
│── route_collection.dart
│── null_safety.dart
│── async_basics.dart
│── mini_bus_management.dart
│
└── README.md
```

### Mini Application Features
- Display bus and driver information.
- Manage bus routes and intermediate stops.
- Calculate total, booked and available seats.
- Validate employee seat bookings.
- Handle driver assignment and nullable information.
- Load route information asynchronously.
- Handle exceptions using try-catch.

### Technologies Used
- Dart Programming Language
- Dart SDK
- Visual Studio Code

### How to Run

Open the terminal in the project root directory and execute:

```bash
dart run dart_practices/day03_basics.dart
```

To run the mini bus management application:

```bash
dart run dart_practices/mini_bus_management.dart
```

### Learning Outcomes
- Understood Dart programming fundamentals.
- Practised functions and collections.
- Implemented null safety and asynchronous programming.
- Developed a console-based bus route and seat management application.

## Day 05 – PHP Foundations, Laravel Structure & Environment Configuration

Day 05 covers PHP fundamentals, arrays/functions, OOP and namespaces (in
`trekso_backend/php_practices/`), Composer/Laravel structure and request
lifecycle documentation, environment and Git security, and the backend
health-check endpoint (`GET /api/health`).

Full report with commands, actual outputs and test results:
[docs/Day-05-Report.md](docs/Day-05-Report.md).

## Day 08 – Laravel API v1 Routing & Controllers

The existing Laravel backend now exposes versioned REST API endpoints under `/api/v1` for employees, buses and trips. See [docs/Day_08_Implementation_Report.md](docs/Day_08_Implementation_Report.md) and [docs/postman/Employee_Bus_Management_API_V1.postman_collection.json](docs/postman/Employee_Bus_Management_API_V1.postman_collection.json).

## Day 13 – Route and Stop Management

Day 13 adds admin route CRUD/status APIs, ordered route-stop management APIs, and the employee active-routes endpoint, with Flutter admin and employee screens. See [docs/Day_13_Route_Stop_Management_Report.md](docs/Day_13_Route_Stop_Management_Report.md).

## Day 09 — Authentication & Role-Based Access Control

Laravel Sanctum bearer-token authentication, login/logout/profile endpoints, role-based middleware and employee/driver/admin dashboards and admin endpoints are implemented in `trekso_backend`. See [trekso_backend/README.md](trekso_backend/README.md) for Sanctum setup, synthetic development test accounts, protected endpoints, Postman collection instructions and testing details.

## Day 12 — Bus and Driver Management

Admin bus CRUD, driver CRUD, driver-to-bus assignment APIs and Flutter admin fleet screens are implemented in `trekso_backend` and `trekso_employee_app`. See [docs/Day_12_Bus_Driver_Management_Report.md](docs/Day_12_Bus_Driver_Management_Report.md) for the schema decision, API contract, authorization, Flutter screens, verification results and remaining follow-ups.
