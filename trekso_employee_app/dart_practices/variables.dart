// ignore_for_file: avoid_print

void main() {
  var employeeName = "Chandrika";
  int employeeId = 101;
  double ticketPrice = 25.50;
  bool isRegistered = true;
  final String busNumber = "AP16AB1234";
  const int totalSeats = 40;

  print("Employee Information:");
  print(employeeName);
  print(employeeId);
  print(ticketPrice);
  print(isRegistered);
  print(busNumber);
  print(totalSeats);

  print("Driver Information:");
  dynamic driverInfo = "Ravi";
  print(driverInfo);

  driverInfo = 9876543210;
  print(driverInfo);

}