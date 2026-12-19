import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import '../models/location_point.dart';
import '../models/tracking_mode.dart';
import '../models/tracking_state.dart';

/// Wraps the platform location APIs (steps 1–3 of the flow).
///
/// Background updates come from the OS itself:
///  * Android: geolocator runs a foreground service with a persistent
///    notification, so updates keep flowing when the app is backgrounded.
///  * iOS: `allowBackgroundLocationUpdates` + the `location` UIBackgroundMode
///    keep CoreLocation delivering updates, with the blue status-bar pill.
class LocationService {
  Future<bool> isServiceEnabled() => Geolocator.isLocationServiceEnabled();

  Future<AppLocationPermission> checkPermission() async {
    final p = await Geolocator.checkPermission();
    return _map(p);
  }

  /// Step 1: foreground first, then upgrade to background ("Always").
  /// Both platforms require asking in that order.
  Future<AppLocationPermission> requestPermission() async {
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    if (p == LocationPermission.whileInUse) {
      // Android 13+: the foreground-service notification needs this.
      await ph.Permission.notification.request();
      final always = await ph.Permission.locationAlways.request();
      if (always.isGranted) return AppLocationPermission.always;
    }
    return _map(p);
  }

  /// Steps 2 & 3: start the OS location service and stream GPS updates.
  Stream<LocationPoint> positionStream(TrackingMode mode) {
    return Geolocator.getPositionStream(locationSettings: _settings(mode))
        .map(LocationPoint.fromPosition);
  }

  static double distanceBetween(LocationPoint a, LocationPoint b) =>
      Geolocator.distanceBetween(
        a.latitude,
        a.longitude,
        b.latitude,
        b.longitude,
      );

  Future<bool> openAppSettings() => Geolocator.openAppSettings();
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  LocationSettings _settings(TrackingMode mode) {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return AndroidSettings(
          accuracy: mode.accuracy,
          distanceFilter: mode.distanceFilter,
          intervalDuration: mode.interval,
          foregroundNotificationConfig: ForegroundNotificationConfig(
            notificationTitle: 'Tracking location',
            notificationText:
                'Location updates continue in the background (${mode.label} mode).',
            notificationChannelName: 'Background location',
            enableWakeLock: mode != TrackingMode.batterySaver,
            setOngoing: true,
          ),
        );
      case TargetPlatform.iOS || TargetPlatform.macOS:
        return AppleSettings(
          accuracy: mode.accuracy,
          distanceFilter: mode.distanceFilter,
          activityType: ActivityType.otherNavigation,
          // Let iOS pause updates when stationary to save battery.
          pauseLocationUpdatesAutomatically: mode == TrackingMode.batterySaver,
          showBackgroundLocationIndicator: true,
          allowBackgroundLocationUpdates: true,
        );
      default:
        return LocationSettings(
          accuracy: mode.accuracy,
          distanceFilter: mode.distanceFilter,
        );
    }
  }

  AppLocationPermission _map(LocationPermission p) => switch (p) {
    LocationPermission.always => AppLocationPermission.always,
    LocationPermission.whileInUse => AppLocationPermission.whileInUse,
    LocationPermission.deniedForever => AppLocationPermission.deniedForever,
    LocationPermission.denied => AppLocationPermission.denied,
    LocationPermission.unableToDetermine => AppLocationPermission.unknown,
  };
}
