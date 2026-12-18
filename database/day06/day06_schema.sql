-- ============================================================================
-- TREKSO Employee Bus Management System
-- Day 06 - MySQL Fundamentals and Database Schema Design
-- ----------------------------------------------------------------------------
-- Project database : trekso_employee_bus_management
-- Storage engine   : InnoDB
-- Character set    : utf8mb4 / utf8mb4_0900_ai_ci
-- Tables           : 12
--
-- This script recreates the reviewed Day 06 project schema exactly as it
-- exists in the MySQL Workbench model
-- (Day06_Employee_Bus_Management_ER_Model.mwb).
--
-- The CREATE TABLE statements are ordered by foreign-key dependency so that
-- every referenced parent table already exists when a child table is created:
--
--   users, roles, user_roles, employees, drivers,
--   buses, routes, stops, route_stops, trips, bookings, boarding_records
--
-- No passwords, credentials or personal data are included in this file.
-- ============================================================================

CREATE DATABASE IF NOT EXISTS trekso_employee_bus_management
    DEFAULT CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

USE trekso_employee_bus_management;

-- ----------------------------------------------------------------------------
-- 1. users
--    Login accounts and basic account information.
--    One-to-one parent of employees and drivers.
-- ----------------------------------------------------------------------------
CREATE TABLE `users` (
    `id` bigint NOT NULL AUTO_INCREMENT,
    `name` varchar(100) NOT NULL,
    `email` varchar(150) NOT NULL,
    `password` varchar(255) NOT NULL,
    `phone` varchar(20) DEFAULT NULL,
    `status` varchar(20) DEFAULT 'Active',
    `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- 2. roles
--    Available user roles (Admin, Employee, Driver).
-- ----------------------------------------------------------------------------
CREATE TABLE `roles` (
    `id` bigint NOT NULL AUTO_INCREMENT,
    `name` varchar(50) NOT NULL,
    `description` varchar(255) DEFAULT NULL,
    `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `name` (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- 3. user_roles
--    Junction table for the many-to-many users <-> roles relationship.
--    UNIQUE (user_id, role_id) prevents duplicate role assignment.
-- ----------------------------------------------------------------------------
CREATE TABLE `user_roles` (
    `id` bigint NOT NULL AUTO_INCREMENT,
    `user_id` bigint NOT NULL,
    `role_id` bigint NOT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `user_id` (`user_id`, `role_id`),
    KEY `role_id` (`role_id`),
    CONSTRAINT `user_roles_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`),
    CONSTRAINT `user_roles_ibfk_2` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- 4. employees
--    Employee-specific profile linked one-to-one to a user account.
-- ----------------------------------------------------------------------------
CREATE TABLE `employees` (
    `id` bigint NOT NULL AUTO_INCREMENT,
    `user_id` bigint NOT NULL,
    `employee_code` varchar(50) NOT NULL,
    `department` varchar(100) DEFAULT NULL,
    `designation` varchar(100) DEFAULT NULL,
    `office_location` varchar(150) DEFAULT NULL,
    `joining_date` date DEFAULT NULL,
    `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `user_id` (`user_id`),
    UNIQUE KEY `employee_code` (`employee_code`),
    CONSTRAINT `employees_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- 5. drivers
--    Driver-specific profile linked one-to-one to a user account.
-- ----------------------------------------------------------------------------
CREATE TABLE `drivers` (
    `id` bigint NOT NULL AUTO_INCREMENT,
    `user_id` bigint NOT NULL,
    `driver_code` varchar(50) NOT NULL,
    `license_number` varchar(100) NOT NULL,
    `license_expiry` date DEFAULT NULL,
    `experience_years` int DEFAULT NULL,
    `availability_status` varchar(30) DEFAULT 'Available',
    `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `user_id` (`user_id`),
    UNIQUE KEY `driver_code` (`driver_code`),
    CONSTRAINT `drivers_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- 6. buses
--    Buses used for employee transportation.
-- ----------------------------------------------------------------------------
CREATE TABLE `buses` (
    `id` bigint NOT NULL AUTO_INCREMENT,
    `bus_number` varchar(50) NOT NULL,
    `bus_name` varchar(100) DEFAULT NULL,
    `capacity` int NOT NULL,
    `bus_type` varchar(50) DEFAULT NULL,
    `status` varchar(30) DEFAULT 'Active',
    `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `bus_number` (`bus_number`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- 7. routes
--    Main route information.
-- ----------------------------------------------------------------------------
CREATE TABLE `routes` (
    `id` bigint NOT NULL AUTO_INCREMENT,
    `route_name` varchar(100) NOT NULL,
    `route_code` varchar(50) NOT NULL,
    `start_location` varchar(150) NOT NULL,
    `end_location` varchar(150) NOT NULL,
    `estimated_duration` int DEFAULT NULL,
    `status` varchar(30) DEFAULT 'Active',
    PRIMARY KEY (`id`),
    UNIQUE KEY `route_code` (`route_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- 8. stops
--    Individual pickup and drop-off locations.
-- ----------------------------------------------------------------------------
CREATE TABLE `stops` (
    `id` bigint NOT NULL AUTO_INCREMENT,
    `stop_name` varchar(150) NOT NULL,
    `address` varchar(255) DEFAULT NULL,
    `latitude` decimal(10,7) DEFAULT NULL,
    `longitude` decimal(10,7) DEFAULT NULL,
    `status` varchar(30) DEFAULT 'Active',
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- 9. route_stops
--    Junction table for the many-to-many routes <-> stops relationship.
--    UNIQUE (route_id, stop_order) prevents two stops sharing one position.
-- ----------------------------------------------------------------------------
CREATE TABLE `route_stops` (
    `id` bigint NOT NULL AUTO_INCREMENT,
    `route_id` bigint NOT NULL,
    `stop_id` bigint NOT NULL,
    `stop_order` int NOT NULL,
    `arrival_time` time DEFAULT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `route_id` (`route_id`, `stop_order`),
    KEY `stop_id` (`stop_id`),
    CONSTRAINT `route_stops_ibfk_1` FOREIGN KEY (`route_id`) REFERENCES `routes` (`id`),
    CONSTRAINT `route_stops_ibfk_2` FOREIGN KEY (`stop_id`) REFERENCES `stops` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- 10. trips
--     Scheduled bus trips, each assigned to a route, a bus and a driver.
-- ----------------------------------------------------------------------------
CREATE TABLE `trips` (
    `id` bigint NOT NULL AUTO_INCREMENT,
    `route_id` bigint NOT NULL,
    `bus_id` bigint NOT NULL,
    `driver_id` bigint NOT NULL,
    `trip_date` date NOT NULL,
    `departure_time` datetime NOT NULL,
    `arrival_time` datetime DEFAULT NULL,
    `status` varchar(30) DEFAULT 'Scheduled',
    `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `route_id` (`route_id`),
    KEY `bus_id` (`bus_id`),
    KEY `driver_id` (`driver_id`),
    CONSTRAINT `trips_ibfk_1` FOREIGN KEY (`route_id`) REFERENCES `routes` (`id`),
    CONSTRAINT `trips_ibfk_2` FOREIGN KEY (`bus_id`) REFERENCES `buses` (`id`),
    CONSTRAINT `trips_ibfk_3` FOREIGN KEY (`driver_id`) REFERENCES `drivers` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- 11. bookings
--     Employee bus bookings for a trip, with pickup and drop-off stops.
--     UNIQUE (employee_id, trip_id) prevents duplicate bookings.
-- ----------------------------------------------------------------------------
CREATE TABLE `bookings` (
    `id` bigint NOT NULL AUTO_INCREMENT,
    `employee_id` bigint NOT NULL,
    `trip_id` bigint NOT NULL,
    `pickup_stop_id` bigint NOT NULL,
    `drop_stop_id` bigint NOT NULL,
    `booking_date` datetime DEFAULT CURRENT_TIMESTAMP,
    `status` varchar(30) DEFAULT 'Pending',
    `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `employee_id` (`employee_id`, `trip_id`),
    KEY `trip_id` (`trip_id`),
    KEY `pickup_stop_id` (`pickup_stop_id`),
    KEY `drop_stop_id` (`drop_stop_id`),
    CONSTRAINT `bookings_ibfk_1` FOREIGN KEY (`employee_id`) REFERENCES `employees` (`id`),
    CONSTRAINT `bookings_ibfk_2` FOREIGN KEY (`trip_id`) REFERENCES `trips` (`id`),
    CONSTRAINT `bookings_ibfk_3` FOREIGN KEY (`pickup_stop_id`) REFERENCES `stops` (`id`),
    CONSTRAINT `bookings_ibfk_4` FOREIGN KEY (`drop_stop_id`) REFERENCES `stops` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- 12. boarding_records
--     Actual boarding and drop-off events for a booking (one-to-one).
--     recorded_by references the user who recorded the event.
-- ----------------------------------------------------------------------------
CREATE TABLE `boarding_records` (
    `id` bigint NOT NULL AUTO_INCREMENT,
    `booking_id` bigint NOT NULL,
    `boarded_at` datetime DEFAULT NULL,
    `dropped_at` datetime DEFAULT NULL,
    `boarding_stop_id` bigint NOT NULL,
    `drop_stop_id` bigint NOT NULL,
    `recorded_by` bigint DEFAULT NULL,
    `status` varchar(30) DEFAULT 'Pending',
    `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `booking_id` (`booking_id`),
    KEY `boarding_stop_id` (`boarding_stop_id`),
    KEY `drop_stop_id` (`drop_stop_id`),
    KEY `recorded_by` (`recorded_by`),
    CONSTRAINT `boarding_records_ibfk_1` FOREIGN KEY (`booking_id`) REFERENCES `bookings` (`id`),
    CONSTRAINT `boarding_records_ibfk_2` FOREIGN KEY (`boarding_stop_id`) REFERENCES `stops` (`id`),
    CONSTRAINT `boarding_records_ibfk_3` FOREIGN KEY (`drop_stop_id`) REFERENCES `stops` (`id`),
    CONSTRAINT `boarding_records_ibfk_4` FOREIGN KEY (`recorded_by`) REFERENCES `users` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- ============================================================================
-- Verification queries (read-only, safe to run after the schema is created)
-- ============================================================================

-- 1. Confirm all 12 tables exist.
SHOW TABLES;

-- 2. List every foreign key and the parent column it references.
SELECT
    TABLE_NAME,
    COLUMN_NAME,
    CONSTRAINT_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'trekso_employee_bus_management'
  AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME, CONSTRAINT_NAME;

-- 3. List every primary key.
SELECT
    TABLE_NAME,
    COLUMN_NAME
FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'trekso_employee_bus_management'
  AND CONSTRAINT_NAME = 'PRIMARY'
ORDER BY TABLE_NAME;

-- 4. List indexes and uniqueness.
SELECT
    TABLE_NAME,
    INDEX_NAME,
    COLUMN_NAME,
    NON_UNIQUE
FROM INFORMATION_SCHEMA.STATISTICS
WHERE TABLE_SCHEMA = 'trekso_employee_bus_management'
ORDER BY TABLE_NAME, INDEX_NAME, SEQ_IN_INDEX;
