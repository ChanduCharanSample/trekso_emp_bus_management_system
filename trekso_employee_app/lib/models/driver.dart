import 'package:trekso_employee_app/models/bus.dart';

/// Driver profile returned by the admin fleet API.
class Driver {
  const Driver({
    required this.id,
    required this.userId,
    required this.driverCode,
    required this.licenseNumber,
    required this.availabilityStatus,
    this.licenseExpiry,
    this.experienceYears,
    this.createdAt,
    this.user,
    this.assignedBus,
  });

  final int id;
  final int userId;
  final String driverCode;
  final String licenseNumber;
  final String availabilityStatus;
  final String? licenseExpiry;
  final int? experienceYears;
  final String? createdAt;
  final DriverUserSummary? user;
  final AssignedBus? assignedBus;

  factory Driver.fromJson(Map<String, dynamic> json) {
    final int? id = _parseInt(json['id']);
    final int? userId = _parseInt(json['user_id']);
    final String driverCode = _readString(json['driver_code']);
    final String licenseNumber = _readString(json['license_number']);

    if (id == null ||
        userId == null ||
        driverCode.isEmpty ||
        licenseNumber.isEmpty) {
      throw const FormatException('Invalid driver payload.');
    }

    final dynamic rawUser = json['user'];
    DriverUserSummary? user;
    if (rawUser is Map) {
      user = DriverUserSummary.fromJson(Map<String, dynamic>.from(rawUser));
    } else if (rawUser != null) {
      throw const FormatException('Invalid driver user payload.');
    }

    final dynamic rawBus = json['assigned_bus'];
    AssignedBus? assignedBus;
    if (rawBus is Map) {
      assignedBus = AssignedBus.fromJson(Map<String, dynamic>.from(rawBus));
    } else if (rawBus != null) {
      throw const FormatException('Invalid assigned bus payload.');
    }

    return Driver(
      id: id,
      userId: userId,
      driverCode: driverCode,
      licenseNumber: licenseNumber,
      licenseExpiry: _nullableString(json['license_expiry']),
      experienceYears: _parseInt(json['experience_years']),
      availabilityStatus: _readString(
        json['availability_status'],
        fallback: 'Available',
      ),
      createdAt: _nullableString(json['created_at']),
      user: user,
      assignedBus: assignedBus,
    );
  }

  bool get isAvailable =>
      availabilityStatus.trim().toLowerCase() == 'available';

  bool get isAssigned => availabilityStatus.trim().toLowerCase() == 'assigned';

  bool get isInactive => availabilityStatus.trim().toLowerCase() == 'inactive';

  String get displayName {
    final String? name = user?.name;
    return name == null || name.isEmpty ? driverCode : name;
  }
}

/// Compact bus details embedded in a driver payload.
class AssignedBus {
  const AssignedBus({
    required this.id,
    required this.busNumber,
    required this.capacity,
    required this.status,
    this.busName,
    this.busType,
  });

  final int id;
  final String busNumber;
  final String? busName;
  final int capacity;
  final String? busType;
  final String status;

  factory AssignedBus.fromJson(Map<String, dynamic> json) {
    final int? id = _parseInt(json['id']);
    final String busNumber = _readString(json['bus_number']);
    final int? capacity = _parseInt(json['capacity']);

    if (id == null || busNumber.isEmpty || capacity == null) {
      throw const FormatException('Invalid assigned bus payload.');
    }

    return AssignedBus(
      id: id,
      busNumber: busNumber,
      busName: _nullableString(json['bus_name']),
      capacity: capacity,
      busType: _nullableString(json['bus_type']),
      status: _readString(json['status'], fallback: 'Inactive'),
    );
  }

  String get displayName {
    final String? name = busName;
    return name == null || name.isEmpty ? busNumber : name;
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
