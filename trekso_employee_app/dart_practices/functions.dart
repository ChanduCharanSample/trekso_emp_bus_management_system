// ignore_for_file: avoid_print


void main() {
  print("===== TREKSO BUS MANAGEMENT SYSTEM =====");

  // 1. Function without parameters
  displayWelcome();

  // 2. Function with parameters
  displayEmployee("Chandrika", 101);

  // 3. Function with return type
  int availableSeats = calculateAvailableSeats(40, 25);
  print("\nAvailable Seats: $availableSeats");

  // 4. Function with multiple parameters
  validateBooking(true, true, availableSeats);

  // 5. Function with optional positional parameter
  displayRoute("Vijayawada", "Hyderabad", "Guntur");

  // 6. Function with named parameters
  displayBusDetails(
    busNumber: "AP16AB1234",
    totalSeats: 40,
    driverName: "Ravi",
  );

  // 7. Arrow function
  int bookedSeats = 25;
  int totalSeats = 40;
  print("\nTotal Booked Seats: ${getBookedSeats(totalSeats, availableSeats)}");

  // 8. Calculate booking amount
  double amount = calculateBookingAmount(2, 50.0);
  print("Total Booking Amount: Rs. $amount");

  // 9. Passenger information
  displayPassenger("Chandrika", "EMP101");
}

// 1. Function without parameters
void displayWelcome() {
  print("Welcome to Trekso!");
}

// 2. Function with parameters
void displayEmployee(String name, int employeeId) {
  print("\n===== EMPLOYEE INFORMATION =====");
  print("Employee Name: $name");
  print("Employee ID: $employeeId");
}

// 3. Function with return type
int calculateAvailableSeats(int totalSeats, int bookedSeats) {
  return totalSeats - bookedSeats;
}

// 4. Function with booking validation
void validateBooking(
  bool isRegistered,
  bool isTripActive,
  int availableSeats,
) {
  print("\n===== BOOKING VALIDATION =====");

  if (!isRegistered) {
    print("Please register first");
  } else if (!isTripActive) {
    print("Trip is not active");
  } else if (availableSeats <= 0) {
    print("Bus is full");
  } else {
    print("Booking successful");
  }
}

// 5. Optional positional parameter
void displayRoute(
  String start,
  String destination, [
  String intermediateStop = "No intermediate stop",
]) {
  print("\n===== ROUTE INFORMATION =====");
  print("Starting Point: $start");
  print("Intermediate Stop: $intermediateStop");
  print("Destination: $destination");
}

// 6. Named parameters
void displayBusDetails({
  required String busNumber,
  required int totalSeats,
  String driverName = "Not Assigned",
}) {
  print("\n===== BUS INFORMATION =====");
  print("Bus Number: $busNumber");
  print("Total Seats: $totalSeats");
  print("Driver Name: $driverName");
}

// 7. Arrow function
int getBookedSeats(int totalSeats, int availableSeats) =>
    totalSeats - availableSeats;

// 8. Calculate total booking amount
double calculateBookingAmount(int numberOfSeats, double ticketPrice) {
  return numberOfSeats * ticketPrice;
}

// 9. Passenger information
void displayPassenger(String passengerName, String employeeId) {
  print("\n===== PASSENGER INFORMATION =====");
  print("Passenger Name: $passengerName");
  print("Employee ID: $employeeId");
}
