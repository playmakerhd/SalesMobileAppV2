import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/field_tracking.dart';
import 'field_tracking_service.dart';
import 'location_service.dart';

class ShiftTracker extends ChangeNotifier {
  ShiftTracker._();
  static final ShiftTracker instance = ShiftTracker._();

  static const _queueKey = 'fieldTracking.queue';
  static const _disclosureKey = 'fieldTracking.disclosureAccepted';
  static const _maxQueue = 3000;
  static const _batchSize = 200;
  static const _minMoveM = 25.0;
  static const _heartbeat = Duration(minutes: 2);
  static const _flushEvery = Duration(seconds: 60);

  FieldTrackingService? _api;
  StreamSubscription<Position>? _positions;
  Timer? _flushTimer;
  final _battery = Battery();
  int? _batteryPct;
  DateTime? _batteryReadAt;
  List<Map<String, dynamic>> _queue = [];
  bool _queueLoaded = false;
  bool _flushing = false;
  GeoFix? _lastQueued;

  bool onShift = false;
  bool busy = false;
  bool canSupervise = false;
  DateTime? shiftStartedAt;
  GeoFix? lastFix;
  DateTime? lastSyncAt;
  String? lastError;

  int get pendingCount => _queue.length;

  void attach(FieldTrackingService api) => _api = api;

  Future<bool> disclosureAccepted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_disclosureKey) ?? false;
  }

  Future<void> acceptDisclosure() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_disclosureKey, true);
  }

  Future<void> refresh() async {
    final api = _api;
    if (api == null) return;
    await _loadQueue();
    try {
      final access = await api.access();
      canSupervise = access.canSupervise;
      final open = access.openShift;
      if (open != null && open.isOpen) {
        shiftStartedAt = open.startedDate;
        if (!onShift) {
          onShift = true;
          await _startStream();
        }
      } else if (onShift) {
        await _stopStream();
        onShift = false;
        shiftStartedAt = null;
      }
      lastError = null;
    } catch (e) {
      lastError = e.toString();
    }
    notifyListeners();
    if (_queue.isNotEmpty) unawaited(flush());
  }

  Future<void> start() async {
    final api = _api;
    if (api == null || busy) return;
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      await LocationService.ensurePermission();
      await LocationService.requestTrackingExtras();
      final shift = await api.startShift();
      shiftStartedAt = shift?.startedDate ?? DateTime.now();
      onShift = true;
      await _loadQueue();
      await _startStream();
      final fix = await LocationService.tryCurrent();
      if (fix != null) await _enqueue(fix, force: true);
    } catch (e) {
      lastError = e.toString();
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> stop() async {
    final api = _api;
    if (api == null || busy) return;
    busy = true;
    notifyListeners();
    try {
      final fix = await LocationService.tryCurrent();
      if (fix != null) await _enqueue(fix, force: true);
      await flush();
      await api.endShift();
      await _stopStream();
      onShift = false;
      shiftStartedAt = null;
      lastError = null;
    } catch (e) {
      lastError = e.toString();
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    if (onShift) {
      try {
        await stop();
      } catch (e) {
        debugPrint('Shift not ended on sign out: $e');
      }
    }
    await _stopStream();
    onShift = false;
    canSupervise = false;
    _api = null;
    notifyListeners();
  }

  Future<void> flush() async {
    final api = _api;
    if (api == null || _flushing || _queue.isEmpty) return;
    _flushing = true;
    try {
      while (_queue.isNotEmpty) {
        final batch = _queue.take(_batchSize).toList();
        final result = await api.sendPings(batch);
        _queue.removeRange(0, batch.length);
        await _saveQueue();
        lastSyncAt = DateTime.now();
        lastError = null;
        if (!result.shiftOpen && onShift && !busy) {
          await _stopStream();
          onShift = false;
          shiftStartedAt = null;
        }
      }
    } catch (e) {
      lastError = 'Location updates waiting to send: ${_queue.length}';
      debugPrint('Ping flush failed: $e');
    } finally {
      _flushing = false;
      notifyListeners();
    }
  }

  LocationSettings _settings() {
    if (!kIsWeb && Platform.isAndroid) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
        intervalDuration: const Duration(seconds: 30),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'On shift',
          notificationText: 'Power Sales Hub is recording your route until you end your shift.',
          notificationChannelName: 'Shift tracking',
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    }
    if (!kIsWeb && (Platform.isIOS || Platform.isMacOS)) {
      return AppleSettings(
        accuracy: LocationAccuracy.high,
        activityType: ActivityType.otherNavigation,
        distanceFilter: 10,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
        allowBackgroundLocationUpdates: true,
      );
    }
    return const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 10);
  }

  Future<void> _startStream() async {
    await _positions?.cancel();
    _positions = Geolocator.getPositionStream(locationSettings: _settings()).listen(
      (position) => _enqueue(LocationService.fromPosition(position)),
      onError: (Object e) {
        lastError = e.toString();
        notifyListeners();
      },
    );
    _flushTimer?.cancel();
    _flushTimer = Timer.periodic(_flushEvery, (_) => flush());
  }

  Future<void> _stopStream() async {
    await _positions?.cancel();
    _positions = null;
    _flushTimer?.cancel();
    _flushTimer = null;
  }

  Future<void> _enqueue(GeoFix fix, {bool force = false}) async {
    lastFix = fix;
    final previous = _lastQueued;
    final moved = previous == null
        ? double.infinity
        : Geolocator.distanceBetween(previous.latitude, previous.longitude, fix.latitude, fix.longitude);
    final waited = previous == null ? _heartbeat : fix.capturedAt.difference(previous.capturedAt);
    if (!force && moved < _minMoveM && waited < _heartbeat) {
      notifyListeners();
      return;
    }
    _lastQueued = fix;
    _queue.add(FieldTrackingService.pingJson(fix, batteryPct: await _batteryLevel()));
    if (_queue.length > _maxQueue) _queue.removeRange(0, _queue.length - _maxQueue);
    await _saveQueue();
    notifyListeners();
    if (_queue.length >= 20) unawaited(flush());
  }

  Future<int?> _batteryLevel() async {
    final readAt = _batteryReadAt;
    if (readAt != null && DateTime.now().difference(readAt) < const Duration(minutes: 5)) return _batteryPct;
    try {
      _batteryPct = await _battery.batteryLevel;
    } catch (_) {
      _batteryPct = null;
    }
    _batteryReadAt = DateTime.now();
    return _batteryPct;
  }

  Future<void> _loadQueue() async {
    if (_queueLoaded) return;
    final prefs = await SharedPreferences.getInstance();
    _queue = (prefs.getStringList(_queueKey) ?? const [])
        .map((e) {
          try {
            return jsonDecode(e) as Map<String, dynamic>;
          } catch (_) {
            return null;
          }
        })
        .whereType<Map<String, dynamic>>()
        .toList();
    _queueLoaded = true;
  }

  Future<void> _saveQueue() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_queueKey, _queue.map(jsonEncode).toList());
  }
}
