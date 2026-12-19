import 'package:geolocator/geolocator.dart';

/// A single processed GPS fix. Pure data: no Flutter or plugin state.
class LocationPoint {
  const LocationPoint({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.speed,
    required this.heading,
    required this.altitude,
    required this.timestamp,
  });

  factory LocationPoint.fromPosition(Position p) => LocationPoint(
    latitude: p.latitude,
    longitude: p.longitude,
    accuracy: p.accuracy,
    speed: p.speed < 0 ? 0 : p.speed,
    heading: p.heading,
    altitude: p.altitude,
    timestamp: p.timestamp,
  );

  final double latitude;
  final double longitude;

  /// Horizontal accuracy in meters.
  final double accuracy;

  /// Speed in m/s.
  final double speed;
  final double heading;
  final double altitude;
  final DateTime timestamp;

  double get speedKmh => speed * 3.6;

  Map<String, dynamic> toJson() => {
    'lat': latitude,
    'lng': longitude,
    'accuracy': accuracy,
    'speed': speed,
    'heading': heading,
    'altitude': altitude,
    'timestamp': timestamp.toUtc().toIso8601String(),
  };
}
