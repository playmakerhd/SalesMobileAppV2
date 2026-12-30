import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../config/app_config.dart';
import '../core/api_client.dart';
import '../models/field_tracking.dart';
import 'location_service.dart';

class FieldTrackingService {
  FieldTrackingService(this._client);
  final ApiClient _client;

  List<Map<String, dynamic>> _maps(dynamic data) =>
      data is List ? data.whereType<Map<String, dynamic>>().toList() : const [];

  static String _iso(DateTime value) {
    final local = value.toLocal();
    final offset = local.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final hours = offset.inHours.abs().toString().padLeft(2, '0');
    final minutes = (offset.inMinutes.abs() % 60).toString().padLeft(2, '0');
    return '${DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(local)}$sign$hours:$minutes';
  }

  static Map<String, dynamic> pingJson(GeoFix fix, {int? batteryPct}) => {
        'latitude': fix.latitude,
        'longitude': fix.longitude,
        'accuracyM': fix.accuracyM,
        'speedMps': fix.speedMps,
        'heading': fix.heading,
        'batteryPct': batteryPct,
        'isMockLocation': fix.isMocked,
        'capturedAt': _iso(fix.capturedAt),
      };

  static String tileUrlTemplate() {
    final sample = AppConfig.instance.buildUri('api/MapTiles/{token}/0/0/0').toString();
    return '${sample.substring(0, sample.length - '0/0/0'.length)}{z}/{x}/{y}';
  }

  Future<FieldTrackingAccess> access() async {
    final data = await _client.get('api/FieldTracking/Access/{token}');
    return FieldTrackingAccess.fromJson(data as Map<String, dynamic>);
  }

  Future<FieldVisit?> recordVisit({
    required FieldVisitType type,
    required String customerId,
    String? shipToId,
    String? documentNumber,
    required GeoFix fix,
    String? notes,
  }) async {
    final data = await _client.post('api/FieldVisit/{token}', body: {
      'visitType': type.apiValue,
      'customerId': customerId,
      'shipToId': shipToId ?? '',
      'documentNumber': documentNumber,
      'latitude': fix.latitude,
      'longitude': fix.longitude,
      'accuracyM': fix.accuracyM,
      'isMockLocation': fix.isMocked,
      'notes': notes,
      'capturedAt': _iso(fix.capturedAt),
    });
    return data is Map<String, dynamic> ? FieldVisit.fromJson(data) : null;
  }

  void recordVisitInBackground({
    required FieldVisitType type,
    required String customerId,
    String? shipToId,
    String? documentNumber,
  }) {
    () async {
      final fix = await LocationService.tryCurrent();
      if (fix == null) return;
      try {
        await recordVisit(type: type, customerId: customerId, shipToId: shipToId, documentNumber: documentNumber, fix: fix);
      } catch (e) {
        debugPrint('Visit not recorded: $e');
      }
    }();
  }

  Future<List<FieldVisit>> visits({String? employeeId, String? customerId, DateTime? from, DateTime? to}) async {
    final fmt = DateFormat('yyyy-MM-dd');
    final data = await _client.get('api/FieldVisits/{token}', query: {
      'EmployeeId': employeeId,
      'CustomerId': customerId,
      'From': from == null ? null : fmt.format(from),
      'To': to == null ? null : fmt.format(to),
    });
    return _maps(data).map(FieldVisit.fromJson).toList();
  }

  Future<List<CustomerGeoLocation>> customerLocations(String customerId) async {
    final data = await _client.get('api/CustomerGeoLocations/{token}', query: {'customerId': customerId});
    return _maps(data).map(CustomerGeoLocation.fromJson).toList();
  }

  Future<CustomerGeoLocation?> saveCustomerLocation({
    required String customerId,
    String? shipToId,
    required GeoFix fix,
    int? geofenceRadiusM,
  }) async {
    final data = await _client.put('api/CustomerGeoLocation/{token}', body: {
      'customerId': customerId,
      'shipToId': shipToId ?? '',
      'latitude': fix.latitude,
      'longitude': fix.longitude,
      'accuracyM': fix.accuracyM,
      'geofenceRadiusM': geofenceRadiusM,
    });
    return data is Map<String, dynamic> ? CustomerGeoLocation.fromJson(data) : null;
  }

  Future<FieldShift?> startShift() async {
    final data = await _client.post('api/FieldShift/Start/{token}');
    return data is Map<String, dynamic> ? FieldShift.fromJson(data) : null;
  }

  Future<void> endShift() async {
    await _client.post('api/FieldShift/End/{token}');
  }

  Future<PingBatchResult> sendPings(List<Map<String, dynamic>> pings) async {
    final data = await _client.post('api/FieldPings/{token}', body: {'pings': pings});
    return PingBatchResult.fromJson(data as Map<String, dynamic>);
  }

  Future<List<LiveRep>> live() async {
    final data = await _client.get('api/FieldTracking/Live/{token}');
    return _maps(data).map(LiveRep.fromJson).toList();
  }

  Future<FieldRoute> route({required String employeeId, required DateTime date}) async {
    final data = await _client.get('api/FieldTracking/Route/{token}', query: {
      'employeeId': employeeId,
      'date': DateFormat('yyyy-MM-dd').format(date),
    });
    return FieldRoute.fromJson(data as Map<String, dynamic>);
  }

  Future<List<CustomerGeoLocation>> customerMap() async {
    final data = await _client.get('api/FieldTracking/CustomerMap/{token}');
    return _maps(data).map(CustomerGeoLocation.fromJson).toList();
  }

  Future<List<FieldRep>> reps() async {
    final data = await _client.get('api/FieldTracking/Reps/{token}');
    return _maps(data).map(FieldRep.fromJson).toList();
  }
}
