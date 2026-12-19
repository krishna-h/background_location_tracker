import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../models/nav_route.dart';

/// Turns two points into a road route with turn-by-turn steps.
abstract interface class RoutingService {
  Future<NavRoute> route(LatLng from, LatLng to);
}

/// OSRM routing. The default server is the public OSRM demo, which is fine
/// for development but has no uptime guarantee and a ~1 request/second
/// limit. For production, point [baseUrl] at your own OSRM server (or swap
/// this class for GraphHopper / Mapbox / Google Directions).
class OsrmRoutingService implements RoutingService {
  OsrmRoutingService({
    http.Client? client,
    this.baseUrl = 'https://router.project-osrm.org',
    this.profile = 'driving',
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;
  final String profile;

  @override
  Future<NavRoute> route(LatLng from, LatLng to) async {
    final uri = Uri.parse(
      '$baseUrl/route/v1/$profile/'
      '${from.longitude},${from.latitude};${to.longitude},${to.latitude}'
      '?overview=full&geometries=geojson&steps=true',
    );
    final res = await _client
        .get(uri, headers: {'User-Agent': 'background_location_tracker/1.0'})
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) {
      throw Exception('Routing failed (HTTP ${res.statusCode})');
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (body['code'] != 'Ok' || (body['routes'] as List).isEmpty) {
      throw Exception('No route found (${body['code']})');
    }

    final r = (body['routes'] as List).first as Map<String, dynamic>;
    final coords = (r['geometry'] as Map)['coordinates'] as List;
    LatLng ll(List<dynamic> c) =>
        LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble());

    final steps = <NavStep>[
      for (final leg in r['legs'] as List)
        for (final s in (leg as Map)['steps'] as List)
          _step(s as Map<String, dynamic>, ll),
    ];

    return NavRoute.build(
      points: [for (final c in coords) ll(c as List)],
      steps: steps,
      distance: (r['distance'] as num).toDouble(),
      duration: (r['duration'] as num).toDouble(),
    );
  }

  NavStep _step(Map<String, dynamic> s, LatLng Function(List<dynamic>) ll) {
    final m = s['maneuver'] as Map<String, dynamic>;
    return NavStep(
      type: m['type'] as String? ?? '',
      modifier: m['modifier'] as String? ?? '',
      name: s['name'] as String? ?? '',
      location: ll(m['location'] as List),
      exit: (m['exit'] as num?)?.toInt(),
    );
  }
}
