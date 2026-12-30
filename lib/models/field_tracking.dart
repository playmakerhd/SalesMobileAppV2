import '../core/json_keys.dart';

String? _str(Map<String, dynamic> json, String key) {
  final v = jsonValue(json, key)?.toString();
  return (v == null || v.isEmpty) ? null : v;
}

double? _num(Map<String, dynamic> json, String key) {
  final v = jsonValue(json, key);
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

int? _int(Map<String, dynamic> json, String key) => _num(json, key)?.round();

bool? _bool(Map<String, dynamic> json, String key) {
  final v = jsonValue(json, key);
  if (v is bool) return v;
  if (v is String) return v.toLowerCase() == 'true';
  return null;
}

DateTime? _date(Map<String, dynamic> json, String key) {
  final v = _str(json, key);
  return v == null ? null : DateTime.tryParse(v);
}

List<Map<String, dynamic>> _maps(dynamic value) =>
    value is List ? value.whereType<Map<String, dynamic>>().toList() : const [];

enum FieldVisitType { checkIn, checkOut, order, quote, payment, geofenceEnter, geofenceExit }

extension FieldVisitTypeApi on FieldVisitType {
  String get apiValue => switch (this) {
        FieldVisitType.checkIn => 'CheckIn',
        FieldVisitType.checkOut => 'CheckOut',
        FieldVisitType.order => 'Order',
        FieldVisitType.quote => 'Quote',
        FieldVisitType.payment => 'Payment',
        FieldVisitType.geofenceEnter => 'GeofenceEnter',
        FieldVisitType.geofenceExit => 'GeofenceExit',
      };

  String get label => switch (this) {
        FieldVisitType.checkIn => 'Checked in',
        FieldVisitType.checkOut => 'Checked out',
        FieldVisitType.order => 'Order',
        FieldVisitType.quote => 'Quote',
        FieldVisitType.payment => 'Payment',
        FieldVisitType.geofenceEnter => 'Arrived',
        FieldVisitType.geofenceExit => 'Left',
      };

  static FieldVisitType? parse(String? value) {
    for (final t in FieldVisitType.values) {
      if (t.apiValue.toLowerCase() == value?.toLowerCase()) return t;
    }
    return null;
  }
}

class GeoFix {
  const GeoFix({
    required this.latitude,
    required this.longitude,
    this.accuracyM,
    this.speedMps,
    this.heading,
    this.isMocked = false,
    required this.capturedAt,
  });

  final double latitude;
  final double longitude;
  final double? accuracyM;
  final double? speedMps;
  final double? heading;
  final bool isMocked;
  final DateTime capturedAt;
}

class FieldVisit {
  const FieldVisit({
    required this.visitId,
    required this.employeeId,
    this.employeeName,
    required this.customerId,
    this.customerName,
    this.shipToId,
    required this.type,
    this.documentNumber,
    required this.latitude,
    required this.longitude,
    this.distanceFromCustomerM,
    this.geofenceRadiusM,
    this.isWithinGeofence,
    this.dwellSeconds,
    this.isMockLocation = false,
    required this.capturedDate,
  });

  final int visitId;
  final String employeeId;
  final String? employeeName;
  final String customerId;
  final String? customerName;
  final String? shipToId;
  final FieldVisitType? type;
  final String? documentNumber;
  final double latitude;
  final double longitude;
  final double? distanceFromCustomerM;
  final int? geofenceRadiusM;
  final bool? isWithinGeofence;
  final int? dwellSeconds;
  final bool isMockLocation;
  final DateTime? capturedDate;

  factory FieldVisit.fromJson(Map<String, dynamic> json) => FieldVisit(
        visitId: _int(json, 'VisitId') ?? 0,
        employeeId: _str(json, 'EmployeeId') ?? '',
        employeeName: _str(json, 'EmployeeName'),
        customerId: _str(json, 'CustomerId') ?? '',
        customerName: _str(json, 'CustomerName'),
        shipToId: _str(json, 'ShipToId'),
        type: FieldVisitTypeApi.parse(_str(json, 'VisitType')),
        documentNumber: _str(json, 'DocumentNumber'),
        latitude: _num(json, 'Latitude') ?? 0,
        longitude: _num(json, 'Longitude') ?? 0,
        distanceFromCustomerM: _num(json, 'DistanceFromCustomerM'),
        geofenceRadiusM: _int(json, 'GeofenceRadiusM'),
        isWithinGeofence: _bool(json, 'IsWithinGeofence'),
        dwellSeconds: _int(json, 'DwellSeconds'),
        isMockLocation: _bool(json, 'IsMockLocation') ?? false,
        capturedDate: _date(json, 'CapturedDate'),
      );
}

class CustomerGeoLocation {
  const CustomerGeoLocation({
    required this.geoLocationId,
    required this.customerId,
    this.customerName,
    required this.shipToId,
    this.shipToName,
    this.address,
    required this.latitude,
    required this.longitude,
    required this.geofenceRadiusM,
    this.capturedBy,
    this.capturedDate,
    this.lastVisitDate,
    this.daysSinceLastVisit,
  });

  final int geoLocationId;
  final String customerId;
  final String? customerName;
  final String shipToId;
  final String? shipToName;
  final String? address;
  final double latitude;
  final double longitude;
  final int geofenceRadiusM;
  final String? capturedBy;
  final DateTime? capturedDate;
  final DateTime? lastVisitDate;
  final int? daysSinceLastVisit;

  bool get isMainAddress => shipToId.isEmpty;

  factory CustomerGeoLocation.fromJson(Map<String, dynamic> json) => CustomerGeoLocation(
        geoLocationId: _int(json, 'GeoLocationId') ?? 0,
        customerId: _str(json, 'CustomerId') ?? '',
        customerName: _str(json, 'CustomerName'),
        shipToId: _str(json, 'ShipToId') ?? '',
        shipToName: _str(json, 'ShipToName'),
        address: _str(json, 'Address'),
        latitude: _num(json, 'Latitude') ?? 0,
        longitude: _num(json, 'Longitude') ?? 0,
        geofenceRadiusM: _int(json, 'GeofenceRadiusM') ?? 150,
        capturedBy: _str(json, 'CapturedBy'),
        capturedDate: _date(json, 'CapturedDate'),
        lastVisitDate: _date(json, 'LastVisitDate'),
        daysSinceLastVisit: _int(json, 'DaysSinceLastVisit'),
      );
}

class FieldShift {
  const FieldShift({required this.shiftId, required this.startedDate, this.endedDate, required this.isOpen});

  final int shiftId;
  final DateTime? startedDate;
  final DateTime? endedDate;
  final bool isOpen;

  factory FieldShift.fromJson(Map<String, dynamic> json) => FieldShift(
        shiftId: _int(json, 'ShiftId') ?? 0,
        startedDate: _date(json, 'StartedDate'),
        endedDate: _date(json, 'EndedDate'),
        isOpen: _bool(json, 'IsOpen') ?? false,
      );
}

class FieldTrackingAccess {
  const FieldTrackingAccess({required this.employeeId, required this.canSupervise, this.openShift});

  final String employeeId;
  final bool canSupervise;
  final FieldShift? openShift;

  factory FieldTrackingAccess.fromJson(Map<String, dynamic> json) {
    final shift = jsonValue(json, 'OpenShift');
    return FieldTrackingAccess(
      employeeId: _str(json, 'EmployeeId') ?? '',
      canSupervise: _bool(json, 'CanSupervise') ?? false,
      openShift: shift is Map<String, dynamic> ? FieldShift.fromJson(shift) : null,
    );
  }
}

class LiveRep {
  const LiveRep({
    required this.employeeId,
    required this.employeeName,
    this.shiftStartedDate,
    this.latitude,
    this.longitude,
    this.accuracyM,
    this.speedMps,
    this.batteryPct,
    this.lastSeenDate,
    this.minutesSinceLastPing,
    required this.signalLost,
    this.currentCustomerName,
  });

  final String employeeId;
  final String employeeName;
  final DateTime? shiftStartedDate;
  final double? latitude;
  final double? longitude;
  final double? accuracyM;
  final double? speedMps;
  final int? batteryPct;
  final DateTime? lastSeenDate;
  final int? minutesSinceLastPing;
  final bool signalLost;
  final String? currentCustomerName;

  bool get hasPosition => latitude != null && longitude != null;

  factory LiveRep.fromJson(Map<String, dynamic> json) => LiveRep(
        employeeId: _str(json, 'EmployeeId') ?? '',
        employeeName: _str(json, 'EmployeeName') ?? _str(json, 'EmployeeId') ?? '',
        shiftStartedDate: _date(json, 'ShiftStartedDate'),
        latitude: _num(json, 'Latitude'),
        longitude: _num(json, 'Longitude'),
        accuracyM: _num(json, 'AccuracyM'),
        speedMps: _num(json, 'SpeedMps'),
        batteryPct: _int(json, 'BatteryPct'),
        lastSeenDate: _date(json, 'LastSeenDate'),
        minutesSinceLastPing: _int(json, 'MinutesSinceLastPing'),
        signalLost: _bool(json, 'SignalLost') ?? false,
        currentCustomerName: _str(json, 'CurrentCustomerName'),
      );
}

class FieldRep {
  const FieldRep({required this.employeeId, required this.employeeName, this.lastShiftDate});

  final String employeeId;
  final String employeeName;
  final DateTime? lastShiftDate;

  factory FieldRep.fromJson(Map<String, dynamic> json) => FieldRep(
        employeeId: _str(json, 'EmployeeId') ?? '',
        employeeName: _str(json, 'EmployeeName') ?? _str(json, 'EmployeeId') ?? '',
        lastShiftDate: _date(json, 'LastShiftDate'),
      );
}

class RoutePoint {
  const RoutePoint({required this.latitude, required this.longitude, this.capturedDate});

  final double latitude;
  final double longitude;
  final DateTime? capturedDate;

  factory RoutePoint.fromJson(Map<String, dynamic> json) => RoutePoint(
        latitude: _num(json, 'Latitude') ?? 0,
        longitude: _num(json, 'Longitude') ?? 0,
        capturedDate: _date(json, 'CapturedDate'),
      );
}

class RouteStop {
  const RouteStop({
    required this.latitude,
    required this.longitude,
    this.arrivedDate,
    this.leftDate,
    required this.durationMinutes,
    this.customerName,
  });

  final double latitude;
  final double longitude;
  final DateTime? arrivedDate;
  final DateTime? leftDate;
  final int durationMinutes;
  final String? customerName;

  factory RouteStop.fromJson(Map<String, dynamic> json) => RouteStop(
        latitude: _num(json, 'Latitude') ?? 0,
        longitude: _num(json, 'Longitude') ?? 0,
        arrivedDate: _date(json, 'ArrivedDate'),
        leftDate: _date(json, 'LeftDate'),
        durationMinutes: _int(json, 'DurationMinutes') ?? 0,
        customerName: _str(json, 'CustomerName'),
      );
}

class FieldRoute {
  const FieldRoute({
    required this.employeeId,
    this.employeeName,
    required this.totalDistanceM,
    required this.pingCount,
    this.firstPingDate,
    this.lastPingDate,
    required this.points,
    required this.stops,
    required this.visits,
  });

  final String employeeId;
  final String? employeeName;
  final double totalDistanceM;
  final int pingCount;
  final DateTime? firstPingDate;
  final DateTime? lastPingDate;
  final List<RoutePoint> points;
  final List<RouteStop> stops;
  final List<FieldVisit> visits;

  factory FieldRoute.fromJson(Map<String, dynamic> json) => FieldRoute(
        employeeId: _str(json, 'EmployeeId') ?? '',
        employeeName: _str(json, 'EmployeeName'),
        totalDistanceM: _num(json, 'TotalDistanceM') ?? 0,
        pingCount: _int(json, 'PingCount') ?? 0,
        firstPingDate: _date(json, 'FirstPingDate'),
        lastPingDate: _date(json, 'LastPingDate'),
        points: _maps(jsonValue(json, 'Points')).map(RoutePoint.fromJson).toList(),
        stops: _maps(jsonValue(json, 'Stops')).map(RouteStop.fromJson).toList(),
        visits: _maps(jsonValue(json, 'Visits')).map(FieldVisit.fromJson).toList(),
      );
}

class PingBatchResult {
  const PingBatchResult({required this.accepted, required this.duplicates, required this.rejected, required this.shiftOpen});

  final int accepted;
  final int duplicates;
  final int rejected;
  final bool shiftOpen;

  factory PingBatchResult.fromJson(Map<String, dynamic> json) => PingBatchResult(
        accepted: _int(json, 'Accepted') ?? 0,
        duplicates: _int(json, 'Duplicates') ?? 0,
        rejected: _int(json, 'Rejected') ?? 0,
        shiftOpen: _bool(json, 'ShiftOpen') ?? false,
      );
}
