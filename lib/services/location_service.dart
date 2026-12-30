import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import '../models/field_tracking.dart';

class LocationUnavailable implements Exception {
  const LocationUnavailable(this.message, {this.canOpenSettings = false});
  final String message;
  final bool canOpenSettings;

  @override
  String toString() => message;
}

class LocationService {
  const LocationService._();

  static Future<void> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationUnavailable('Turn on location (GPS) on this phone and try again.', canOpenSettings: true);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationUnavailable('Location permission was not granted.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationUnavailable('Location permission is blocked. Allow it in the app settings.', canOpenSettings: true);
    }
  }

  static Future<GeoFix> current({Duration timeout = const Duration(seconds: 12)}) async {
    await ensurePermission();
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(accuracy: LocationAccuracy.high, timeLimit: timeout),
      );
      return fromPosition(position);
    } on TimeoutException {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null && DateTime.now().difference(last.timestamp).inMinutes < 2) {
        return fromPosition(last);
      }
      throw const LocationUnavailable('Could not get a GPS fix. Move outside or near a window and try again.');
    }
  }

  static Future<GeoFix?> tryCurrent() async {
    try {
      return await current(timeout: const Duration(seconds: 8));
    } catch (e) {
      debugPrint('Location unavailable: $e');
      return null;
    }
  }

  static GeoFix fromPosition(Position position) => GeoFix(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyM: position.accuracy,
        speedMps: position.speed < 0 ? null : position.speed,
        heading: position.heading < 0 ? null : position.heading,
        isMocked: position.isMocked,
        capturedAt: position.timestamp.toLocal(),
      );

  static Future<void> requestTrackingExtras() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      if (await ph.Permission.notification.isDenied) {
        await ph.Permission.notification.request();
      }
      if (await ph.Permission.ignoreBatteryOptimizations.isDenied) {
        await ph.Permission.ignoreBatteryOptimizations.request();
      }
    } catch (e) {
      debugPrint('Tracking extras not granted: $e');
    }
  }

  static Future<void> openSettings() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  static String describeDistance(double meters) =>
      meters < 1000 ? '${meters.round()} m' : '${(meters / 1000).toStringAsFixed(meters < 10000 ? 1 : 0)} km';
}
