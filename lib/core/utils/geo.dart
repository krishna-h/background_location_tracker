import 'dart:math';

import 'package:latlong2/latlong.dart';

const _distance = Distance();

double metersBetween(LatLng a, LatLng b) =>
    _distance.as(LengthUnit.Meter, a, b);

/// Where the rider is relative to a route polyline.
class RouteProgress {
  const RouteProgress({
    required this.segment,
    required this.along,
    required this.offRoute,
    required this.snapped,
  });

  /// Index of the route segment (points[segment] → points[segment + 1]).
  final int segment;

  /// Meters travelled along the route from its start.
  final double along;

  /// Meters from the rider to the closest point on the route.
  final double offRoute;

  /// Closest point on the route.
  final LatLng snapped;
}

/// Cumulative distance (m) from the first point to each point.
List<double> cumulativeDistances(List<LatLng> points) {
  final cum = List<double>.filled(points.length, 0);
  for (var i = 1; i < points.length; i++) {
    cum[i] = cum[i - 1] + metersBetween(points[i - 1], points[i]);
  }
  return cum;
}

/// Projects [p] onto the polyline (local flat-earth approximation, accurate
/// to well under a meter at city scale).
RouteProgress? projectOnRoute(List<LatLng> points, List<double> cum, LatLng p) {
  if (points.isEmpty) return null;
  if (points.length == 1) {
    return RouteProgress(
      segment: 0,
      along: 0,
      offRoute: metersBetween(points.first, p),
      snapped: points.first,
    );
  }

  final kx = cos(p.latitude * pi / 180) * 111320.0;
  const ky = 110540.0;
  (double, double) xy(LatLng q) =>
      ((q.longitude - p.longitude) * kx, (q.latitude - p.latitude) * ky);

  var best = double.infinity;
  var bestSeg = 0;
  var bestT = 0.0;
  for (var i = 0; i < points.length - 1; i++) {
    final (ax, ay) = xy(points[i]);
    final (bx, by) = xy(points[i + 1]);
    final dx = bx - ax, dy = by - ay;
    final len2 = dx * dx + dy * dy;
    final t = len2 == 0 ? 0.0 : (-(ax * dx + ay * dy) / len2).clamp(0.0, 1.0);
    final cx = ax + t * dx, cy = ay + t * dy;
    final d = sqrt(cx * cx + cy * cy);
    if (d < best) {
      best = d;
      bestSeg = i;
      bestT = t;
    }
  }

  final a = points[bestSeg], b = points[bestSeg + 1];
  return RouteProgress(
    segment: bestSeg,
    along: cum[bestSeg] + bestT * (cum[bestSeg + 1] - cum[bestSeg]),
    offRoute: best,
    snapped: LatLng(
      a.latitude + bestT * (b.latitude - a.latitude),
      a.longitude + bestT * (b.longitude - a.longitude),
    ),
  );
}
