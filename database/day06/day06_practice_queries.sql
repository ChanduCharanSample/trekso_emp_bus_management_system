-- ============================================================================
-- TREKSO Employee Bus Management System
-- Day 06 - MySQL Fundamentals and Database Schema Design
-- ----------------------------------------------------------------------------
-- PRACTICE QUERIES - Task 1 and Task 2
--
-- This file contains the MySQL practice work only. It uses a separate
-- practice database (trekso_practice) and is completely independent of the
-- project schema in day06_schema.sql.
--
-- Task 1 : MySQL fundamentals - database/table creation, data types,
--          constraints, INSERT, SELECT, UPDATE, DELETE.
-- Task 2 : Relationships - primary keys, foreign keys, referential
--          integrity, INNER JOIN, junction table and UNIQUE constraint.
--
-- No passwords, credentials or personal data are included in this file.
-- ============================================================================


-- ============================================================================
-- TASK 1 - MYSQL FUNDAMENTALS
-- ============================================================================

-- 1.1 Environment check
SELECT VERSION();
SHOW DATABASES;

-- 1.2 Create and select the practice database
CREATE DATABASE trekso_practice;
USE trekso_practice;

-- 1.3 Create a practice employee table
--     Demonstrates BIGINT, VARCHAR, BOOLEAN, TIMESTAMP,
--     PRIMARY KEY, AUTO_INCREMENT, NOT NULL, UNIQUE and DEFAULT.
CREATE TABLE employees (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    employee_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE,
    department VARCHAR(100),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 1.4 Inspect the created structure
DESCRIBE employees;

-- 1.5 Insert sample records
INSERT INTO employees
(employee_name, email, department)
VALUES
('Ravi', 'ravi@example.com', 'Technology'),
('Reena', 'reena@example.com', 'HR');

-- 1.6 Retrieve all records
SELECT * FROM employees;

-- 1.7 Retrieve selected columns only
SELECT employee_name, email
FROM employees;

-- 1.8 Update a record
UPDATE employees
SET department = 'Operations'
WHERE id = 1;

-- 1.9 Confirm the update
SELECT * FROM employees;

-- 1.10 Delete a record
DELETE FROM employees
WHERE id = 2;

-- 1.11 Confirm the delete
SELECT * FROM employees;


-- ============================================================================
-- TASK 2 - DATABASE RELATIONSHIPS AND NORMALIZATION
-- ============================================================================

-- 2.1 Continue in the practice database
USE trekso_practice;

-- 2.2 Parent table: buses
--     bus_number is UNIQUE so the same bus cannot be registered twice.
CREATE TABLE buses (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    bus_number VARCHAR(50) NOT NULL UNIQUE,
    capacity INT NOT NULL
);

-- 2.3 Child table: trips
--     One-to-many relationship: one bus can be assigned to many trips.
--     bus_id is a FOREIGN KEY referencing buses(id).
CREATE TABLE trips (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    bus_id BIGINT NOT NULL,
    destination VARCHAR(100) NOT NULL,
    departure_time DATETIME NOT NULL,

    FOREIGN KEY (bus_id)
    REFERENCES buses(id)
);

-- 2.4 Insert parent records first (referential integrity)
INSERT INTO buses (bus_number, capacity)
VALUES
('AP16AB1234', 40),
('AP16CD5678', 35);

SELECT * FROM buses;

-- 2.5 Insert child records that reference existing buses
INSERT INTO trips (bus_id, destination, departure_time)
VALUES
(1, 'Vijayawada', '2026-12-19 08:00:00'),
(1, 'Guntur', '2026-12-19 10:00:00'),
(2, 'Hyderabad', '2026-12-19 06:00:00');

SELECT * FROM trips;

-- 2.6 INNER JOIN - combine parent and child rows
SELECT
    buses.bus_number,
    buses.capacity,
    trips.destination,
    trips.departure_time
FROM buses
INNER JOIN trips
ON buses.id = trips.bus_id;

-- 2.7 Referential integrity check
--     This INSERT is expected to FAIL with MySQL error 1452 because bus_id 99
--     does not exist in the buses table. It proves the foreign key is enforced.
INSERT INTO trips (bus_id, destination, departure_time)
VALUES
(99, 'Chennai', '2026-12-19 09:00:00');

-- 2.8 Junction-style table: bookings
--     Demonstrates two foreign keys plus a UNIQUE constraint that prevents
--     the same employee from booking the same trip twice.
CREATE TABLE bookings (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    employee_id BIGINT NOT NULL,
    trip_id BIGINT NOT NULL,
    booking_status ENUM(
        'Pending',
        'Confirmed',
        'Cancelled'
    ) DEFAULT 'Pending',

    FOREIGN KEY (employee_id)
        REFERENCES employees(id),

    FOREIGN KEY (trip_id)
        REFERENCES trips(id),

    UNIQUE (employee_id, trip_id)
);

-- 2.9 Confirm the practice tables
SHOW TABLES;
