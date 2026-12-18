# Day 06 – MySQL Fundamentals and Database Schema Design

Database deliverables for the Trekso Employee Bus Management System.

## Files

| File | Description |
| --- | --- |
| `day06_schema.sql` | Creates the `trekso_employee_bus_management` database and all 12 project tables in foreign-key dependency order. |
| `day06_practice_queries.sql` | Task 1 and Task 2 practice work in the separate `trekso_practice` database (CREATE, INSERT, SELECT, UPDATE, DELETE, JOIN and foreign-key examples). |
| `Day06_Employee_Bus_Management_ER_Model.mwb` | Editable MySQL Workbench ER model for the 12-table schema. |
| `Day06_Task5_ER_Diagram.png` | Exported ER diagram (Task 5). |

## Project schema

- Database: `trekso_employee_bus_management`
- Engine: InnoDB
- Character set: `utf8mb4` / `utf8mb4_0900_ai_ci`

| # | Table | Purpose |
| --- | --- | --- |
| 1 | `users` | Login accounts |
| 2 | `roles` | User roles (Admin, Employee, Driver) |
| 3 | `user_roles` | Many-to-many users ↔ roles |
| 4 | `employees` | Employee profiles (one-to-one with `users`) |
| 5 | `drivers` | Driver profiles (one-to-one with `users`) |
| 6 | `buses` | Bus fleet |
| 7 | `routes` | Bus routes |
| 8 | `stops` | Pickup and drop-off stops |
| 9 | `route_stops` | Many-to-many routes ↔ stops with stop order |
| 10 | `trips` | Scheduled trips (route + bus + driver) |
| 11 | `bookings` | Employee bookings (employee + trip + stops) |
| 12 | `boarding_records` | Actual boarding/drop-off per booking |

## Foreign-key relationships

| Parent | Child | Relationship |
| --- | --- | --- |
| `users` | `employees` | One-to-one (`employees.user_id` UNIQUE) |
| `users` | `drivers` | One-to-one (`drivers.user_id` UNIQUE) |
| `users` | `user_roles` | One-to-many |
| `roles` | `user_roles` | One-to-many |
| `routes` | `route_stops` | One-to-many |
| `stops` | `route_stops` | One-to-many |
| `routes` | `trips` | One-to-many |
| `buses` | `trips` | One-to-many over time |
| `drivers` | `trips` | One-to-many over time |
| `employees` | `bookings` | One-to-many |
| `trips` | `bookings` | One-to-many |
| `stops` | `bookings` | One-to-many (pickup and drop-off) |
| `bookings` | `boarding_records` | One-to-one (`boarding_records.booking_id` UNIQUE) |
| `stops` | `boarding_records` | One-to-many (boarding and drop-off) |
| `users` | `boarding_records` | One-to-many (`recorded_by`) |

## Import

```bash
mysql -u <user> -p < database/day06/day06_schema.sql
```

The script only creates the database and tables. It does not insert data and
contains no credentials or personal information.

## Practice database

`day06_practice_queries.sql` uses its own database (`trekso_practice`) and
never touches the project schema. Run it separately if you want to repeat the
Task 1 and Task 2 exercises.
