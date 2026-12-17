# PHP Practices — TREKSO Day 05

This folder contains the Day 05 PHP learning exercises. It is intentionally
kept outside `app/`, `routes/` and `database/` so the practice code can never be
executed by the Laravel application.

| File | Task | Topics |
| --- | --- | --- |
| `01_php_fundamentals.php` | Task 1 | Variables, constants, data types, operators, conditionals, loops, error handling |
| `02_arrays_and_functions.php` | Task 2 | Indexed/associative/multidimensional arrays, array functions, functions, scope, reusable helpers |
| `03_oop_demo.php` | Task 3 | Classes, objects, constructors, access modifiers, inheritance, namespaces, `use` |
| `src/Models/Employee.php` | Task 3 | Namespaced `Employee` class |
| `src/Models/Driver.php` | Task 3 | Namespaced `Driver` class extending `Employee` |
| `src/Services/BusRouteService.php` | Task 3 | Namespaced service that groups employees by route |

## Run the exercises

From `trekso_backend`:

```sh
php php_practices/01_php_fundamentals.php
php php_practices/02_arrays_and_functions.php
php php_practices/03_oop_demo.php
```

Validate syntax without running:

```sh
php -l php_practices/01_php_fundamentals.php
php -l php_practices/02_arrays_and_functions.php
php -l php_practices/03_oop_demo.php
php -l php_practices/src/Models/Employee.php
php -l php_practices/src/Models/Driver.php
php -l php_practices/src/Services/BusRouteService.php
```

All examples use employee and bus-route data so they stay close to the Trekso
domain without touching real application models.
