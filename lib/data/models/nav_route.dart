import 'package:latlong2/latlong.dart';

import '../../core/utils/geo.dart';

/// One turn-by-turn instruction.
class NavStep {
  const NavStep({
    required this.type,
    required this.modifier,
    required this.name,
    required this.location,
    this.exit,
    this.at = 0,
  });

  /// OSRM maneuver type: depart, turn, roundabout, arrive, …
  final String type;

  /// left, right, slight left, sharp right, straight, uturn, …
  final String modifier;

  /// Road name after the maneuver (may be empty).
  final String name;
  final LatLng location;

  /// Roundabout exit number.
  final int? exit;

  /// Meters from the route start to this maneuver.
  final double at;

  NavStep withAt(double at) => NavStep(
    type: type,
    modifier: modifier,
    name: name,
    location: location,
    exit: exit,
    at: at,
  );

  String get instruction {
    final onto = name.isEmpty ? '' : ' onto $name';
    if (modifier == 'uturn') return 'Make a U-turn$onto';
    return switch (type) {
      'depart' => name.isEmpty ? 'Head out' : 'Head out on $name',
      'arrive' => 'Arrive at destination',
      'turn' || 'end of road' => 'Turn $modifier$onto',
      'roundabout' || 'rotary' || 'roundabout turn' =>
        exit != null
            ? 'At the roundabout, take exit $exit$onto'
            : 'Enter the roundabout',
      'fork' => 'Keep $modifier at the fork$onto',
      'merge' => 'Merge $modifier$onto',
      'on ramp' => 'Take the ramp$onto',
      'off ramp' => 'Take the exit$onto',
      _ =>
        modifier == 'straight' || modifier.isEmpty
            ? 'Continue straight$onto'
            : 'Continue $modifier$onto',
    };
  }
}

/// A road route from the rider to a stop.
class NavRoute {
  NavRoute._({
    required this.points,
    required this.cumulative,
    required this.steps,
    required this.distance,
    required this.duration,
    required this.isDirect,
  });

  /// Builds a route and places each step along it.
  factory NavRoute.build({
    required List<LatLng> points,
    required List<NavStep> steps,
    required double distance,
    required double duration,
    bool isDirect = false,
  }) {
    final cum = cumulativeDistances(points);
    var from = 0;
    final placed = <NavStep>[];
    for (final step in steps) {
      // Nearest vertex at or after the previous step's (steps are ordered).
      var best = from;
      var bestD = double.infinity;
      for (var i = from; i < points.length; i++) {
        final d = metersBetween(points[i], step.location);
        if (d < bestD) {
          bestD = d;
          best = i;
        }
      }
      from = best;
      placed.add(step.withAt(cum.isEmpty ? 0 : cum[best]));
    }
    return NavRoute._(
      points: points,
      cumulative: cum,
      steps: placed,
      distance: distance,
      duration: duration,
      isDirect: isDirect,
    );
  }

  /// Straight line, used when road routing is unavailable.
  factory NavRoute.direct(LatLng from, LatLng to) {
    final d = metersBetween(from, to);
    return NavRoute.build(
      points: [from, to],
      steps: [
        NavStep(type: 'depart', modifier: '', name: '', location: from),
        NavStep(type: 'arrive', modifier: '', name: '', location: to),
      ],
      distance: d,
      duration: d / 5.5, // ≈20 km/h
      isDirect: true,
    );
  }

  final List<LatLng> points;
  final List<double> cumulative;
  final List<NavStep> steps;

  /// Meters.
  final double distance;

  /// Seconds.
  final double duration;

  /// True for the straight-line fallback.
  final bool isDirect;

  double get length => cumulative.isEmpty ? 0 : cumulative.last;
}
