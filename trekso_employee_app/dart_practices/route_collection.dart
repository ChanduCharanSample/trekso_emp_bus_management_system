// ignore_for_file: avoid_print


void main() {
  // ------------------------------------
  // 1. LIST - Bus Stops
  // ------------------------------------

  print("===== LIST: BUS STOPS =====");

  List<String> busStops = [
    "Vijayawada",
    "Guntur",
    "Ongole",
    "Nellore",
  ];

  print("Original Bus Stops:");

  for (String stop in busStops) {
    print(stop);
  }

  // Access an element
  print("\nFirst Bus Stop: ${busStops[0]}");

  // Add a new stop
  busStops.add("Chennai");
  print("After Adding Chennai: $busStops");

  // Remove a stop
  busStops.remove("Ongole");
  print("After Removing Ongole: $busStops");

  print("Total Bus Stops: ${busStops.length}");

  // ------------------------------------
  // 2. SET - Unique Bus Routes
  // ------------------------------------

  print("\n===== SET: UNIQUE BUS ROUTES =====");

  Set<String> routes = {
    "Vijayawada - Hyderabad",
    "Vijayawada - Chennai",
    "Vijayawada - Guntur",
    "Vijayawada - Hyderabad", // Duplicate
  };

  print("Original Routes: $routes");

  // Add a new route
  routes.add("Vijayawada - Bangalore");

  // Adding a duplicate will not create another entry
  routes.add("Vijayawada - Hyderabad");

  // Remove a route
  routes.remove("Vijayawada - Guntur");

  print("Updated Routes: $routes");
  print("Total Unique Routes: ${routes.length}");

  // ------------------------------------
  // 3. MAP - Bus Details
  // ------------------------------------

  print("\n===== MAP: BUS DETAILS =====");

  Map<String, dynamic> busDetails = {
    "busId": 101,
    "busNumber": "AP16AB1234",
    "driverName": "Ravi",
    "totalSeats": 40,
    "bookedSeats": 25,
  };

  print("Bus Details:");

  busDetails.forEach((key, value) {
    print("$key : $value");
  });

  // Update driver name
  busDetails["driverName"] = "Ramesh";

  // Add route information
  busDetails["route"] = "Vijayawada - Hyderabad";

  // Calculate available seats
  int availableSeats =
      (busDetails["totalSeats"] as int) -
      (busDetails["bookedSeats"] as int);

  busDetails["availableSeats"] = availableSeats;

  print("\nUpdated Bus Details:");

  busDetails.forEach((key, value) {
    print("$key : $value");
  });

  // ------------------------------------
  // 4. MAP - Seat Availability
  // ------------------------------------

  print("\n===== MAP: SEAT STATUS =====");

  Map<int, String> seatStatus = {
    1: "Available",
    2: "Available",
    3: "Booked",
    4: "Available",
    5: "Booked",
  };

  print("Original Seat Status: $seatStatus");

  // Update seat 2 status
  seatStatus[2] = "Booked";

  print("\nUpdated Seat Status:");

  seatStatus.forEach((seatNumber, status) {
    print("Seat $seatNumber : $status");
  });

  print("\n===== TASK 5 COMPLETED =====");
}
