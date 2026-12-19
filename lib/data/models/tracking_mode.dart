import 'package:geolocator/geolocator.dart';

/// Step 5 of the flow: trade accuracy for battery.
enum TrackingMode {
  highAccuracy(
    label: 'Precise',
    description: 'Best GPS, every 5 m / 2 s. Ride-sharing & navigation.',
    accuracy: LocationAccuracy.bestForNavigation,
    distanceFilter: 5,
    interval: Duration(seconds: 2),
  ),
  balanced(
    label: 'Balanced',
    description: 'GPS + Wi-Fi, every 20 m / 10 s. Food delivery & fitness.',
    accuracy: LocationAccuracy.high,
    distanceFilter: 20,
    interval: Duration(seconds: 10),
  ),
  batterySaver(
    label: 'Saver',
    description: 'Wi-Fi & cell towers, every 100 m / 30 s. Lowest drain.',
    accuracy: LocationAccuracy.medium,
    distanceFilter: 100,
    interval: Duration(seconds: 30),
  );

  const TrackingMode({
    required this.label,
    required this.description,
    required this.accuracy,
    required this.distanceFilter,
    required this.interval,
  });

  final String label;
  final String description;
  final LocationAccuracy accuracy;

  /// Minimum movement in meters before a new update is delivered.
  final int distanceFilter;
  final Duration interval;
}
