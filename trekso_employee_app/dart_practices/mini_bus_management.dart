// ignore_for_file: avoid_print

import 'dart:async';

void main() async {
  print("====================================");
  print(" TREKSO BUS ROUTE & SEAT MANAGEMENT");
  print("====================================");

  // 1. BUS INFORMATION

  int busId = 101;
  String busNumber = "AP16AB1234";
  int totalSeats = 40;
  int bookedSeats = 25;

  print("\n===== BUS INFORMATION =====");
  print("Bus ID: $busId");
  print("Bus Number: $busNumber");
  print("Total Seats: $totalSeats");

  // 2. DRIVER INFORMATION

  String? driverName = "Ravi";
  String? driverContact = "9876543210";

  print("\n===== DRIVER INFORMATION =====");

  if (driverName != null) {
    print("Driver Name: $driverName");
  } else {
    print("No Driver Assigned");
  }

  print("Driver Contact: ${driverContact ?? "Not Available"}");

  // 3. ROUTE INFORMATION

  String routeId = "RT101";
  String startLocation = "Vijayawada";
  String destination = "Hyderabad";

  List<String> intermediateStops = [
    "Guntur",
    "Suryapet",
    "Nalgonda",
  ];

  Set<String> uniqueStops = {
    "Vijayawada",
    "Guntur",
    "Suryapet",
    "Nalgonda",
    "Hyderabad",
  };

  print("\n===== ROUTE INFORMATION =====");
  print("Route ID: $routeId");
  print("Start: $startLocation");
  print("Destination: $destination");

  print("Intermediate Stops:");

  for (String stop in intermediateStops) {
    print(stop);
  }

  print("Total Unique Stops: ${uniqueStops.length}");

  // 4. SEAT MANAGEMENT

  int availableSeats = calculateAvailableSeats(
    totalSeats,
    bookedSeats,
  );

  print("\n===== SEAT MANAGEMENT =====");
  print("Total Seats: $totalSeats");
  print("Booked Seats: $bookedSeats");
  print("Available Seats: $availableSeats");

  // 5. NEW BOOKING VALIDATION

  bool isRegisteredEmployee = true;
  bool isTripActive = true;

  print("\n===== BOOKING VALIDATION =====");

  if (validateBooking(
    isRegisteredEmployee,
    isTripActive,
    availableSeats,
  )) {
    print("Booking is allowed!");

    bookedSeats++;

    print("One Seat Booked Successfully!");
  } else {
    print("Booking is not allowed.");
  }

  // Recalculate available seats

  availableSeats = calculateAvailableSeats(
    totalSeats,
    bookedSeats,
  );

  print("\nUpdated Booked Seats: $bookedSeats");
  print("Updated Available Seats: $availableSeats");

  // 6. DRIVER ASSIGNMENT

  print("\n===== DRIVER ASSIGNMENT =====");

  driverName = assignDriver(driverName);

  print("Assigned Driver: $driverName");

  // 7. ASYNCHRONOUS ROUTE LOADING

  print("\n===== ASYNC ROUTE LOADING =====");

  try {
    await loadRouteInformation();

    print("Route Information Loaded Successfully!");
  } catch (error) {
    print("Error Loading Route: $error");
  }

  // 8. FINAL SUMMARY

  print("\n===== FINAL BUS SUMMARY =====");

  Map<String, dynamic> busSummary = {
    "Bus ID": busId,
    "Bus Number": busNumber,
    "Driver": driverName ?? "Not Assigned",
    "Route": "$startLocation - $destination",
    "Total Seats": totalSeats,
    "Booked Seats": bookedSeats,
    "Available Seats": availableSeats,
  };

  busSummary.forEach((key, value) {
    print("$key: $value");
  });

  print("\n====================================");
  print(" DAY 03 TASK 8 COMPLETED");
  print("====================================");
}

// Function to calculate available seats

int calculateAvailableSeats(int totalSeats, int bookedSeats) {
  return totalSeats - bookedSeats;
}

// Function to validate booking

bool validateBooking(
  bool isRegisteredEmployee,
  bool isTripActive,
  int availableSeats,
) {
  return isRegisteredEmployee &&
      isTripActive &&
      availableSeats > 0;
}

// Function to assign a driver

String assignDriver(String? driverName) {
  return driverName ?? "New Driver Assigned";
}

// Asynchronous function to load route information

Future<void> loadRouteInformation() async {
  print("Fetching Route Information...");

  await Future.delayed(Duration(seconds: 2));

  print("Route: Vijayawada - Hyderabad");
  print("Stops: Guntur, Suryapet, Nalgonda");
}
