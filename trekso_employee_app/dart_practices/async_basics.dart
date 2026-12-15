// ignore_for_file: avoid_print


import 'dart:async';

void main() async {
  print("===== TREKSO BUS MANAGEMENT =====");

  print("\n1. Synchronous Programming");

  print("Loading Employee Information");
  print("Loading Bus Information");
  print("Loading Driver Information");

  print("\n2. Asynchronous Programming");

  await loadEmployeeData();

  await loadRouteData();

  await loadSeatData();

  print("\n3. Error Handling");

  try {
    await loadBusDetails();
  } catch (error) {
    print("Error occurred: $error");
  }

  print("\n===== TASK 7 COMPLETED =====");
}

// Function to load employee data
Future<void> loadEmployeeData() async {
  print("\nLoading Employee Data...");

  await Future.delayed(Duration(seconds: 2));

  print("Employee Data Loaded Successfully!");
}

// Function to load route data
Future<void> loadRouteData() async {
  print("\nLoading Route Data...");

  await Future.delayed(Duration(seconds: 2));

  print("Route: Vijayawada - Hyderabad");
}

// Function to load seat availability
Future<void> loadSeatData() async {
  print("\nLoading Seat Availability...");

  await Future.delayed(Duration(seconds: 2));

  int totalSeats = 40;
  int bookedSeats = 25;

  int availableSeats = totalSeats - bookedSeats;

  print("Total Seats: $totalSeats");
  print("Booked Seats: $bookedSeats");
  print("Available Seats: $availableSeats");
}

// Function to simulate an error
Future<void> loadBusDetails() async {
  print("\nFetching Bus Details...");

  await Future.delayed(Duration(seconds: 2));

  throw Exception("Unable to fetch bus details!");
}
