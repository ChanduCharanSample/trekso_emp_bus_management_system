class EmployeeProfile {
  const EmployeeProfile({
    required this.id,
    required this.employeeCode,
    required this.name,
    required this.email,
    this.phone,
    this.department,
    this.designation,
    this.officeLocation,
    this.joiningDate,
  });

  final int id;
  final String employeeCode;
  final String name;
  final String email;
  final String? phone;
  final String? department;
  final String? designation;
  final String? officeLocation;
  final String? joiningDate;

  factory EmployeeProfile.fromJson(Map<String, dynamic> json) {
    final dynamic id = json['id'];
    final dynamic code = json['employee_code'];
    final dynamic name = json['name'];
    final dynamic email = json['email'];
    if (id is! int || code is! String || name is! String || email is! String) {
      throw const FormatException('Invalid employee profile.');
    }
    String? optional(String key) {
      final dynamic value = json[key];
      if (value != null && value is! String) {
        throw const FormatException('Invalid employee profile.');
      }
      return value as String?;
    }

    return EmployeeProfile(
      id: id,
      employeeCode: code,
      name: name,
      email: email,
      phone: optional('phone'),
      department: optional('department'),
      designation: optional('designation'),
      officeLocation: optional('office_location'),
      joiningDate: optional('joining_date'),
    );
  }
}
