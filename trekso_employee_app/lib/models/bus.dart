/// Bus record returned by the admin fleet API.
class Bus {
  const Bus({
    required this.id,
    required this.busNumber,
    required this.capacity,
    required this.status,
    this.busName,
    this.busType,
    this.createdAt,
    this.assignedDriver,
  });

  final int id;
  final String busNumber;
  final String? busName;
  final int capacity;
  final String? busType;
  final String status;
  final String? createdAt;
  final AssignedDriver? assignedDriver;

  factory Bus.fromJson(Map<String, dynamic> json) {
    final int? id = _parseInt(json['id']);
    final String busNumber = _readString(json['bus_number']);
    final int? capacity = _parseInt(json['capacity']);

    if (id == null || busNumber.isEmpty || capacity == null) {
      throw const FormatException('Invalid bus payload.');
    }

    final dynamic rawDriver = json['assigned_driver'];
    AssignedDriver? assignedDriver;
    if (rawDriver is Map) {
      assignedDriver = AssignedDriver.fromJson(
        Map<String, dynamic>.from(rawDriver),
      );
    } else if (rawDriver != null) {
      throw const FormatException('Invalid assigned driver payload.');
    }

    return Bus(
      id: id,
      busNumber: busNumber,
      busName: _nullableString(json['bus_name']),
      capacity: capacity,
      busType: _nullableString(json['bus_type']),
      status: _readString(json['status'], fallback: 'Inactive'),
      createdAt: _nullableString(json['created_at']),
      assignedDriver: assignedDriver,
    );
  }

  bool get isActive => status.trim().toLowerCase() == 'active';

  String get displayName {
    final String? name = busName;
    return name == null || name.isEmpty ? busNumber : name;
  }

  String get typeLabel => busType ?? 'Standard';
}

/// Compact driver details embedded in a bus payload.
class AssignedDriver {
  const AssignedDriver({
    required this.id,
    required this.userId,
    required this.driverCode,
    required this.licenseNumber,
    required this.availabilityStatus,
    this.licenseExpiry,
    this.experienceYears,
    this.user,
  });

  final int id;
  final int userId;
  final String driverCode;
  final String licenseNumber;
  final String availabilityStatus;
  final String? licenseExpiry;
  final int? experienceYears;
  final DriverUserSummary? user;

  factory AssignedDriver.fromJson(Map<String, dynamic> json) {
    final int? id = _parseInt(json['id']);
    final String driverCode = _readString(json['driver_code']);
    final String licenseNumber = _readString(json['license_number']);

    if (id == null || driverCode.isEmpty || licenseNumber.isEmpty) {
      throw const FormatException('Invalid driver payload.');
    }

    final dynamic rawUser = json['user'];
    DriverUserSummary? user;
    if (rawUser is Map) {
      user = DriverUserSummary.fromJson(Map<String, dynamic>.from(rawUser));
    }

    return AssignedDriver(
      id: id,
      userId: _parseInt(json['user_id']) ?? 0,
      driverCode: driverCode,
      licenseNumber: licenseNumber,
      availabilityStatus: _readString(
        json['availability_status'],
        fallback: 'Assigned',
      ),
      licenseExpiry: _nullableString(json['license_expiry']),
      experienceYears: _parseInt(json['experience_years']),
      user: user,
    );
  }

  String get displayName {
    final String? name = user?.name;
    return name == null || name.isEmpty ? driverCode : name;
  }
}

/// Safe linked-user details returned for a driver profile.
class DriverUserSummary {
  const DriverUserSummary({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.status,
  });

  final int id;
  final String name;
  final String email;
  final String? phone;
  final String? status;

  factory DriverUserSummary.fromJson(Map<String, dynamic> json) {
    final int? id = _parseInt(json['id']);
    final String name = _readString(json['name']);
    final String email = _readString(json['email']);

    if (id == null || name.isEmpty || email.isEmpty) {
      throw const FormatException('Invalid user payload.');
    }

    return DriverUserSummary(
      id: id,
      name: name,
      email: email,
      phone: _nullableString(json['phone']),
      status: _nullableString(json['status']),
    );
  }
}

int? _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

String _readString(dynamic value, {String fallback = ''}) {
  if (value is String) {
    final String trimmed = value.trim();
    if (trimmed.isNotEmpty) return trimmed;
  }
  return fallback;
}

String? _nullableString(dynamic value) {
  if (value is! String) return null;
  final String trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}
