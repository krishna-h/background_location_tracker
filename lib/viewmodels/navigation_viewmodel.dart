import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../core/providers/providers.dart';
import '../core/utils/geo.dart';
import '../data/models/location_point.dart';
import '../data/models/nav_route.dart';
import '../data/services/routing_service.dart';
import 'rider_viewmodel.dart';
import 'tracking_viewmodel.dart';

class NavigationState {
  const NavigationState({
    this.target,
    this.fix,
    this.route,
    this.progress,
    this.loading = false,
    this.notice,
    this.speed = 0,
    this.heading = 0,
  });

  /// m/s — from GPS, or derived from the last two fixes when GPS has none.
  final double speed;

  /// Degrees clockwise from north, same fallback as [speed].
  final double heading;

  final LatLng? target;
  final LocationPoint? fix;
  final NavRoute? route;
  final RouteProgress? progress;
  final bool loading;

  /// e.g. "showing direct line" when routing failed.
  final String? notice;

  double get _along => progress?.along ?? 0;

  double? get remainingMeters {
    final r = route;
    if (r == null) return null;
    return (r.length - _along).clamp(0, double.infinity);
  }

  double? get remainingSeconds {
    final r = route, m = remainingMeters;
    if (r == null || m == null || r.length == 0) return null;
    return r.duration * (m / r.length);
  }

  DateTime? get arrivalTime {
    final s = remainingSeconds;
    return s == null ? null : DateTime.now().add(Duration(seconds: s.round()));
  }

  /// The next maneuver ahead of the rider.
  NavStep? get nextStep {
    final r = route;
    if (r == null) return null;
    for (final s in r.steps) {
      if (s.type == 'depart') continue;
      if (s.at > _along + 5) return s;
    }
    return r.steps.isEmpty ? null : r.steps.last;
  }

  double? get distanceToNextStep {
    final s = nextStep;
    return s == null ? null : (s.at - _along).clamp(0, double.infinity);
  }

  /// The part of the route still ahead (drawn on the map).
  List<LatLng> get remainingPoints {
    final r = route, p = progress;
    if (r == null) return const [];
    if (p == null) return r.points;
    return [p.snapped, ...r.points.skip(p.segment + 1)];
  }

  NavigationState copyWith({
    LocationPoint? Function()? fix,
    NavRoute? Function()? route,
    RouteProgress? Function()? progress,
    bool? loading,
    String? Function()? notice,
    double? speed,
    double? heading,
  }) => NavigationState(
    target: target,
    fix: fix != null ? fix() : this.fix,
    route: route != null ? route() : this.route,
    progress: progress != null ? progress() : this.progress,
    loading: loading ?? this.loading,
    notice: notice != null ? notice() : this.notice,
    speed: speed ?? this.speed,
    heading: heading ?? this.heading,
  );
}

/// In-app turn-by-turn navigation to the active order's next stop.
/// Auto-disposed: routing stops as soon as the page closes.
final navigationViewModelProvider =
    NotifierProvider.autoDispose<NavigationViewModel, NavigationState>(
      NavigationViewModel.new,
    );

class NavigationViewModel extends Notifier<NavigationState> {
  /// Farther than this from the route → fetch a new one.
  static const double offRouteMeters = 50;
  static const rerouteCooldown = Duration(seconds: 10);

  late RoutingService _routing;
  int _token = 0;
  DateTime _lastFetch = DateTime(0);

  @override
  NavigationState build() {
    _routing = ref.watch(routingServiceProvider);
    // Rebuilds (and re-routes) when the stop changes: restaurant → customer.
    final target = ref.watch(
      riderViewModelProvider.select((s) => s.active?.target),
    );
    ref.listen(trackingViewModelProvider.select((s) => s.current), (_, p) {
      if (p != null) _onLocation(p);
    });

    final fix = ref.read(trackingViewModelProvider).current;
    if (target != null && fix != null) Future.microtask(() => _fetch(fix));
    return NavigationState(target: target, fix: fix, loading: target != null);
  }

  Future<void> retry() async {
    final fix = state.fix;
    if (fix != null) await _fetch(fix);
  }

  Future<void> _fetch(LocationPoint from) async {
    final target = state.target;
    if (target == null) return;
    final token = ++_token;
    _lastFetch = DateTime.now();
    state = state.copyWith(loading: true);

    final origin = LatLng(from.latitude, from.longitude);
    NavRoute route;
    String? notice;
    try {
      route = await _routing.route(origin, target);
    } catch (_) {
      route = NavRoute.direct(origin, target);
      notice = 'Road route unavailable — showing direct line.';
    }
    if (!ref.mounted || token != _token) return;

    state = state.copyWith(
      route: () => route,
      loading: false,
      notice: () => notice,
    );
    _updateProgress(state.fix ?? from);
  }

  void _onLocation(LocationPoint p) {
    // Some devices (and simulators) report no speed/heading: derive them.
    var speed = p.speed;
    var heading = p.heading >= 0 && p.speed > 0 ? p.heading : state.heading;
    final prev = state.fix;
    if (prev != null) {
      final a = LatLng(prev.latitude, prev.longitude);
      final b = LatLng(p.latitude, p.longitude);
      final d = metersBetween(a, b);
      final dt = p.timestamp.difference(prev.timestamp).inMilliseconds / 1000;
      if (speed <= 0 && dt > 0) speed = d / dt;
      if ((p.heading < 0 || p.speed <= 0) && d > 3) {
        heading = (const Distance().bearing(a, b) + 360) % 360;
      }
    }
    state = state.copyWith(fix: () => p, speed: speed, heading: heading);
    if (state.target == null) return;
    if (state.route == null) {
      if (_token == 0) _fetch(p); // first fix arrived after opening
      return;
    }
    _updateProgress(p);

    final off = state.progress?.offRoute ?? 0;
    final cooled = DateTime.now().difference(_lastFetch) > rerouteCooldown;
    if (off > offRouteMeters && !state.loading && cooled) {
      state = state.copyWith(notice: () => 'Rerouting…');
      _fetch(p);
    }
  }

  void _updateProgress(LocationPoint p) {
    final r = state.route;
    if (r == null) return;
    state = state.copyWith(
      progress: () => projectOnRoute(
        r.points,
        r.cumulative,
        LatLng(p.latitude, p.longitude),
      ),
    );
  }
}
