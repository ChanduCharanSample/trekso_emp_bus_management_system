/// Roles recognized by the Trekso employee application.
enum UserRole { employee, driver, admin }

/// Authenticated Trekso user model.
class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.status,
    this.roles = const <String>[],
  });

  final int id;
  final String name;
  final String email;
  final String? phone;
  final String? status;
  final List<String> roles;

  /// Builds a [User] from the user object returned by the Laravel API.
  factory User.fromJson(Map<String, dynamic> json) {
    final int? id = _parseId(json['id']);
    final String name = _readString(json['name']);
    final String email = _readString(json['email']);

    if (id == null || name.isEmpty || email.isEmpty) {
      throw const FormatException('Invalid user payload.');
    }

    return User(
      id: id,
      name: name,
      email: email,
      phone: _nullableString(json['phone']),
      status: _nullableString(json['status']),
      roles: _parseRoles(json['roles']),
    );
  }

  /// Lower-cased role names for safe, case-insensitive comparisons.
  Set<String> get normalizedRoles =>
      roles.map((String role) => role.trim().toLowerCase()).toSet();

  /// Resolves the dashboard role from backend-provided roles only.
  ///
  /// Admin is selected only when the backend explicitly returns an Admin role.
  UserRole? get primaryRole {
    final Set<String> normalized = normalizedRoles;
    if (normalized.contains('admin')) {
      return UserRole.admin;
    }
    if (normalized.contains('driver')) {
      return UserRole.driver;
    }
    if (normalized.contains('employee')) {
      return UserRole.employee;
    }
    return null;
  }

  String get displayRole =>
      roles.isEmpty ? 'No role assigned' : roles.join(', ');

  static int? _parseId(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value.trim());
    }
    return null;
  }

  static String _readString(dynamic value) =>
      value is String ? value.trim() : '';

  static String? _nullableString(dynamic value) {
    if (value is! String) {
      return null;
    }
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static List<String> _parseRoles(dynamic value) {
    if (value is! List) {
      return const <String>[];
    }

    final List<String> parsed = <String>[];
    for (final dynamic item in value) {
      String? roleName;
      if (item is String) {
        roleName = item.trim();
      } else if (item is Map) {
        final dynamic name = item['name'];
        if (name is String) {
          roleName = name.trim();
        }
      }

      if (roleName != null &&
          roleName.isNotEmpty &&
          !parsed.contains(roleName)) {
        parsed.add(roleName);
      }
    }

    return List<String>.unmodifiable(parsed);
  }
}
