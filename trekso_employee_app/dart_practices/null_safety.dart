// ignore_for_file: avoid_print

void main() {
  print("===== DART NULL SAFETY =====");

  // 1. Non-nullable variable
  String employeeName = "Chandrika";

  // 2. Nullable variable
  String? driverName;

  print("\nEmployee Name: $employeeName");
  print("Driver Name: $driverName");

  // 3. Assigning a value to nullable variable
  driverName = "Ravi";

  print("\nUpdated Driver Name: $driverName");

  // 4. Null-aware operator (?.)
  print("\n===== NULL-AWARE OPERATOR =====");

  String? assignedDriver;

  print("Driver Name Length: ${assignedDriver?.length}");

  assignedDriver = "Ravi";

  print("Driver Name Length: ${assignedDriver?.length}");

  // 5. Null-coalescing operator (??)
  print("\n===== DEFAULT VALUE OPERATOR =====");

  String? contactNumber;

  String contact = contactNumber ?? "Contact Not Available";

  print("Driver Contact: $contact");

  contactNumber = "9876543210";

  contact = contactNumber ?? "Contact Not Available";

  print("Updated Driver Contact: $contact");

  // 6. Null assertion operator (!)
  print("\n===== NULL ASSERTION OPERATOR =====");

  String? busNumber = "AP16AB1234";

  print("Bus Number Length: ${busNumber!.length}");

  // 7. Null-aware assignment operator (??=)
  print("\n===== NULL-AWARE ASSIGNMENT =====");

  String? routeName;

  routeName ??= "Vijayawada - Hyderabad";

  print("Route Name: $routeName");

  // 8. Driver assignment example
  print("\n===== DRIVER ASSIGNMENT =====");

  String? driver;

  if (driver != null) {
    print("Driver Assigned: $driver");
  } else {
    print("No Driver Assigned");
  }

  driver = "Ravi";

  if (driver != null) {
    print("Driver Assigned: $driver");
  } else {
    print("No Driver Assigned");
  }

  print("\n===== TASK 6 COMPLETED =====");
}
