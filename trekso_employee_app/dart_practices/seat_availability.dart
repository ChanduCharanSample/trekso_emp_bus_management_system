// ignore_for_file: avoid_print

void main() {
  // 1. Bus seat information
  int totalSeats = 40;
  int bookedSeats = 25;

  // 2. Arithmetic operator
  int availableSeats = totalSeats - bookedSeats;

  // 3. Employee and trip information
  bool isRegistered = true;
  bool isTripActive = true;

  // 4. Comparison operator
  bool seatsAvailable = availableSeats > 0;

  // 5. Logical operators
  bool canBook =
      isRegistered && isTripActive && seatsAvailable;

  // Display bus information
  print("===== BUS SEAT AVAILABILITY =====");
  print("Total Seats: $totalSeats");
  print("Booked Seats: $bookedSeats");
  print("Available Seats: $availableSeats");
  print("Seats Available: $seatsAvailable");

  // 6. Conditional statements
  print("\n===== BOOKING ELIGIBILITY =====");

  if (!isRegistered) {
    print("Please register first");
  } else if (!isTripActive) {
    print("Trip is not active");
  } else if (availableSeats == 0) {
    print("Bus is full");
  } else {
    print("You are eligible to book");
  }

  print("Booking Eligible: $canBook");

  // 7. Switch statement - Trip Status
  String tripStatus = "active";

  print("\n===== TRIP STATUS =====");

  switch (tripStatus) {
    case "scheduled":
      print("Trip is Scheduled");
      break;

    case "active":
      print("Trip is Currently Active");
      break;

    case "completed":
      print("Trip has been Completed");
      break;

    case "cancelled":
      print("Trip has been Cancelled");
      break;

    default:
      print("Invalid Trip Status");
  }
}
