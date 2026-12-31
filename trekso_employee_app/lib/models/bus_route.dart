/// Route record returned by the admin and employee route APIs.
class BusRoute {
  const BusRoute({
    required this.id,
    required this.routeName,
    required this.routeCode,
    required this.startLocation,
    required this.endLocation,
    required this.status,
    this.description,
    this.estimatedDuration,
    this.stopsCount = 0,
    this.tripsCount = 0,
    this.stops = const <RouteStop>[],
  });

  final int id;
  final String routeName;
  final String routeCode;
  final String startLocation;
  final String endLocation;
  final String? description;
  final int? estimatedDuration;
  final String status;
  final int stopsCount;
  final int tripsCount;
  final List<RouteStop> stops;

  factory BusRoute.fromJson(Map<String, dynamic> json) {
    final int? id = _parseInt(json['id']);
    final String routeName = _readString(json['route_name']);
    final String routeCode = _readString(json['route_code']);
    final String startLocation = _readString(json['start_location']);
    final String endLocation = _readString(json['end_location']);

    if (id == null ||
        routeName.isEmpty ||
        routeCode.isEmpty ||
        startLocation.isEmpty ||
        endLocation.isEmpty) {
      throw const FormatException('Invalid route payload.');
    }

    final dynamic rawStops = json['stops'];
    final List<RouteStop> stops = <RouteStop>[];
    if (rawStops is List) {
      for (final dynamic item in rawStops) {
        if (item is! Map) {
          throw const FormatException('Invalid route stop payload.');
        }
        stops.add(RouteStop.fromJson(Map<String, dynamic>.from(item)));
      }
    } else if (rawStops != null) {
      throw const FormatException('Invalid route stops payload.');
    }

    final List<RouteStop> orderedStops = List<RouteStop>.from(stops)
      ..sort((RouteStop a, RouteStop b) {
        final int byOrder = a.stopOrder.compareTo(b.stopOrder);
        return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
      });

    return BusRoute(
      id: id,
      routeName: routeName,
      routeCode: routeCode,
      startLocation: startLocation,
      endLocation: endLocation,
      description: _nullableString(json['description']),
      estimatedDuration: _parseInt(json['estimated_duration']),
      status: _readString(json['status'], fallback: 'Inactive'),
      stopsCount: _parseInt(json['stops_count']) ?? orderedStops.length,
      tripsCount: _parseInt(json['trips_count']) ?? 0,
      stops: List<RouteStop>.unmodifiable(orderedStops),
    );
  }

  bool get isActive => status.trim().toLowerCase() == 'active';

  String get statusLabel => isActive ? 'Active' : 'Inactive';

  String get durationLabel {
    final int? minutes = estimatedDuration;
    if (minutes == null) return 'Not provided';
    return '$minutes minutes';
  }

  String get routePath => '$startLocation → $endLocation';

  int get nextStopOrder {
    int highest = 0;
    for (final RouteStop stop in stops) {
      if (stop.stopOrder > highest) highest = stop.stopOrder;
    }
    return highest + 1;
  }
}

/// A stop attached to a route with its sequence and pickup/drop flags.
class RouteStop {
  const RouteStop({
    required this.id,
    required this.stopId,
    required this.stopName,
    required this.address,
    required this.stopOrder,
    required this.isPickupPoint,
    required this.isDropPoint,
    this.routeStopId,
    this.arrivalTime,
    this.status = 'Active',
  });

  /// Master stop identifier used by the admin stop endpoints.
  final int id;

  /// Route-stop mapping primary key when returned by admin endpoints.
  final int? routeStopId;
  final int stopId;
  final String stopName;
  final String address;
  final int stopOrder;
  final String? arrivalTime;
  final bool isPickupPoint;
  final bool isDropPoint;
  final String status;

  factory RouteStop.fromJson(Map<String, dynamic> json) {
    final int? id = _parseInt(json['id']) ?? _parseInt(json['stop_id']);
    final int? stopId = _parseInt(json['stop_id']) ?? id;
    final String stopName = _readString(json['stop_name']);
    final String address = _readString(json['address']);
    final int? stopOrder = _parseInt(json['stop_order']);

    if (id == null ||
        stopId == null ||
        stopName.isEmpty ||
        address.isEmpty ||
        stopOrder == null) {
      throw const FormatException('Invalid route stop payload.');
    }

    return RouteStop(
      id: id,
      routeStopId: _parseInt(json['route_stop_id']) ?? id,
      stopId: stopId,
      stopName: stopName,
      address: address,
      stopOrder: stopOrder,
      arrivalTime: _nullableString(json['arrival_time']),
      isPickupPoint: _readBool(json['is_pickup_point'], fallback: true),
      isDropPoint: _readBool(json['is_drop_point'], fallback: true),
      status: _readString(json['status'], fallback: 'Active'),
    );
  }

  bool get isActive => status.trim().toLowerCase() == 'active';

  String get availabilityLabel {
    if (isPickupPoint && isDropPoint) return 'Pickup & drop';
    if (isPickupPoint) return 'Pickup only';
    if (isDropPoint) return 'Drop only';
    return 'Unavailable for pickup and drop';
  }
}

int? _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

bool _readBool(dynamic value, {required bool fallback}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final String normalized = value.trim().toLowerCase();
    if (normalized == 'true' || normalized == '1') return true;
    if (normalized == 'false' || normalized == '0') return false;
  }
  return fallback;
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
