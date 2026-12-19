import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass.dart';
import '../../data/models/delivery_order.dart';
import '../../data/models/nav_route.dart';
import '../../viewmodels/navigation_viewmodel.dart';
import '../../viewmodels/rider_viewmodel.dart';
import '../home/widgets/formatters.dart';
import '../home/widgets/map_card.dart';

/// Full-screen, in-app turn-by-turn navigation to the next stop.
class NavigationView extends ConsumerStatefulWidget {
  const NavigationView({super.key});

  static Route<void> route() => PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (_, _, _) => const NavigationView(),
    transitionsBuilder: (_, a, _, child) => FadeTransition(
      opacity: a,
      child: ScaleTransition(
        scale: Tween(
          begin: 0.97,
          end: 1.0,
        ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
        child: child,
      ),
    ),
  );

  @override
  ConsumerState<NavigationView> createState() => _NavigationViewState();
}

class _NavigationViewState extends ConsumerState<NavigationView> {
  final _map = MapController();
  bool _ready = false;
  bool _follow = true;
  bool _fitted = false;

  /// Camera follows the rider, rotated so the direction of travel is up.
  void _followRider(NavigationState s) {
    final fix = s.fix;
    if (!_ready || fix == null) return;
    final moving = s.speed > 1.5;
    _map.moveAndRotate(
      LatLng(fix.latitude, fix.longitude),
      17,
      moving ? -s.heading : _map.camera.rotation,
    );
  }

  /// Shows the whole route once when it first loads.
  void _fitRoute(NavigationState s) {
    final pts = s.route?.points;
    if (!_ready || pts == null || pts.length < 2) return;
    _map.fitCamera(
      CameraFit.coordinates(
        coordinates: pts,
        padding: const EdgeInsets.fromLTRB(40, 200, 40, 300),
        maxZoom: 17,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nav = ref.watch(navigationViewModelProvider);
    final order = ref.watch(riderViewModelProvider.select((s) => s.active));

    // Delivered (or cancelled): close the map.
    ref.listen(riderViewModelProvider.select((s) => s.active?.id), (_, id) {
      if (id == null && mounted) Navigator.of(context).maybePop();
    });
    ref.listen(navigationViewModelProvider, (prev, next) {
      if (prev?.route == null && next.route != null && !_fitted) {
        _fitted = true;
        _fitRoute(next);
        // Then settle into follow mode.
        Future.delayed(const Duration(milliseconds: 1800), () {
          if (mounted && _follow) {
            _followRider(ref.read(navigationViewModelProvider));
          }
        });
      } else if (_follow && _fitted && prev?.fix != next.fix) {
        _followRider(next);
      }
    });

    if (order == null) return const Scaffold(body: SizedBox.shrink());

    final dark = context.isDark;
    final fix = nav.fix;
    final me = fix == null ? null : LatLng(fix.latitude, fix.longitude);
    final toPickup = order.stage.headingToPickup;
    final atStop =
        order.stage == OrderStage.atPickup ||
        order.stage == OrderStage.atDropoff;

    return Scaffold(
      body: Stack(
        children: [
          // ── Map ──────────────────────────────────────────────────────────
          Positioned.fill(
            child: FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: me ?? order.target,
                initialZoom: 16,
                onMapReady: () {
                  _ready = true;
                  if (nav.route != null) {
                    _fitted = true;
                    _followRider(nav);
                  }
                },
                onPositionChanged: (_, hasGesture) {
                  if (hasGesture && _follow) setState(() => _follow = false);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  tileBuilder: dark ? darkModeTileBuilder : null,
                  userAgentPackageName:
                      'com.example.background_location_tracker',
                ),
                if (nav.remainingPoints.length > 1)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: nav.remainingPoints,
                        strokeWidth: 8,
                        gradientColors: const [
                          AppColors.cyan,
                          AppColors.violet,
                        ],
                        borderStrokeWidth: 3,
                        borderColor: Colors.white.withValues(alpha: 0.85),
                        pattern: nav.route?.isDirect == true
                            ? StrokePattern.dashed(segments: const [14, 10])
                            : const StrokePattern.solid(),
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: order.pickup,
                      width: 44,
                      height: 52,
                      alignment: Alignment.topCenter,
                      rotate: true,
                      child: StopPin(
                        stop: MapStop(
                          point: order.pickup,
                          icon: Icons.storefront_rounded,
                          color: AppColors.amber,
                          highlighted: toPickup,
                        ),
                      ),
                    ),
                    Marker(
                      point: order.dropoff,
                      width: 44,
                      height: 52,
                      alignment: Alignment.topCenter,
                      rotate: true,
                      child: StopPin(
                        stop: MapStop(
                          point: order.dropoff,
                          icon: Icons.home_rounded,
                          color: AppColors.pink,
                          highlighted: !toPickup,
                        ),
                      ),
                    ),
                    if (me != null)
                      Marker(
                        point: me,
                        width: 54,
                        height: 54,
                        child: _RiderArrow(heading: nav.heading),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // ── Top: close + next maneuver ───────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GlassButton(
                        icon: Icons.close_rounded,
                        tooltip: 'Close map',
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ManeuverBanner(
                          nav: nav,
                          atStop: atStop,
                          order: order,
                        ),
                      ),
                    ],
                  ),
                  if (nav.notice != null) ...[
                    const SizedBox(height: 8),
                    GlassContainer(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      borderRadius: 14,
                      tint: AppColors.amber,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: AppColors.amber,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              nav.notice!,
                              style: TextStyle(
                                fontSize: 12,
                                color: context.onSurface,
                              ),
                            ),
                          ),
                          if (nav.route?.isDirect == true) ...[
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: ref
                                  .read(navigationViewModelProvider.notifier)
                                  .retry,
                              child: const Text(
                                'Retry',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.cyan,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // ── Right: recenter / overview ───────────────────────────────────
          Positioned(
            right: 12,
            bottom: 300,
            child: Column(
              children: [
                GlassButton(
                  icon: Icons.route_rounded,
                  tooltip: 'Show whole route',
                  onPressed: nav.route == null
                      ? null
                      : () {
                          setState(() => _follow = false);
                          _fitRoute(nav);
                        },
                ),
                const SizedBox(height: 10),
                GlassButton(
                  icon: _follow
                      ? Icons.navigation_rounded
                      : Icons.my_location_rounded,
                  gradient: _follow ? null : AppColors.brandGradient,
                  tooltip: 'Follow me',
                  onPressed: () {
                    setState(() => _follow = true);
                    _followRider(nav);
                  },
                ),
              ],
            ),
          ),

          // ── Left: speed ──────────────────────────────────────────────────
          if (fix != null)
            Positioned(
              left: 12,
              bottom: 300,
              child: GlassContainer(
                width: 64,
                height: 64,
                padding: EdgeInsets.zero,
                borderRadius: 32,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      (nav.speed * 3.6).toStringAsFixed(0),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: context.onSurface,
                        height: 1,
                      ),
                    ),
                    Text(
                      'km/h',
                      style: TextStyle(fontSize: 10, color: context.muted),
                    ),
                  ],
                ),
              ),
            ),

          // ── Bottom: trip panel ───────────────────────────────────────────
          Positioned(
            left: 12,
            right: 12,
            bottom: 0,
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.only(bottom: 12),
              child: _TripPanel(nav: nav, order: order, atStop: atStop),
            ),
          ),
        ],
      ),
    );
  }
}

class _ManeuverBanner extends StatelessWidget {
  const _ManeuverBanner({
    required this.nav,
    required this.atStop,
    required this.order,
  });

  final NavigationState nav;
  final bool atStop;
  final DeliveryOrder order;

  @override
  Widget build(BuildContext context) {
    final step = nav.nextStep;
    final String title;
    final String subtitle;
    final IconData icon;

    if (atStop) {
      icon = Icons.where_to_vote_rounded;
      title = 'You have arrived';
      subtitle = order.stage.headingToPickup
          ? order.restaurantName
          : order.customerName;
    } else if (step == null) {
      icon = Icons.alt_route_rounded;
      title = nav.loading ? 'Finding the best route…' : 'Waiting for GPS…';
      subtitle =
          'To ${order.stage.headingToPickup ? order.restaurantName : order.customerName}';
    } else {
      icon = maneuverIcon(step);
      title = step.instruction;
      subtitle = 'in ${formatDistance(nav.distanceToNextStep ?? 0)}';
    }

    return GlassContainer(
      padding: const EdgeInsets.all(12),
      borderRadius: 22,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.violet.withValues(alpha: 0.5),
                  blurRadius: 14,
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 30),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.cyan,
                  ),
                ),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: context.onSurface,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TripPanel extends ConsumerWidget {
  const _TripPanel({
    required this.nav,
    required this.order,
    required this.atStop,
  });

  final NavigationState nav;
  final DeliveryOrder order;
  final bool atStop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.read(riderViewModelProvider.notifier);
    final toPickup = order.stage.headingToPickup;
    final secs = nav.remainingSeconds;
    final arrival = nav.arrivalTime;
    final isFinal = order.stage == OrderStage.atDropoff;

    return GlassContainer(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      borderRadius: 28,
      blur: 24,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                atStop
                    ? 'Arrived'
                    : formatEta(secs == null ? null : (secs / 60).ceil()),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: atStop ? AppColors.green : context.onSurface,
                  height: 1,
                ),
              ),
              const SizedBox(width: 10),
              if (!atStop)
                Expanded(
                  child: Text(
                    '${formatDistance(nav.remainingMeters ?? 0)}'
                    '${arrival == null ? '' : ' · arrive ${formatClock(arrival).substring(0, 5)}'}',
                    style: TextStyle(fontSize: 14, color: context.muted),
                  ),
                )
              else
                const Spacer(),
              GlassButton(
                size: GlassButtonSize.small,
                icon: Icons.call_rounded,
                tooltip: 'Call customer',
                onPressed: vm.callCustomer,
              ),
              const SizedBox(width: 8),
              GlassButton(
                size: GlassButtonSize.small,
                icon: Icons.open_in_new_rounded,
                tooltip: 'Open in Google Maps',
                onPressed: vm.navigateToTarget,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: toPickup ? AppColors.amber : AppColors.pink,
                ),
                child: Icon(
                  toPickup ? Icons.storefront_rounded : Icons.home_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      toPickup ? order.restaurantName : order.customerName,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: context.onSurface,
                      ),
                    ),
                    Text(
                      '${order.stage.title} · '
                      '${toPickup ? order.restaurantAddress : order.customerAddress}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: context.muted),
                    ),
                  ],
                ),
              ),
              if (!toPickup && order.cashToCollect > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: AppColors.amber.withValues(alpha: 0.18),
                  ),
                  child: Text(
                    'Cash ${formatMoney(order.cashToCollect)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: context.onSurface,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          GlassButton(
            size: GlassButtonSize.large,
            expand: true,
            gradient: isFinal
                ? const LinearGradient(
                    colors: [AppColors.green, AppColors.cyan],
                  )
                : AppColors.brandGradient,
            icon: isFinal
                ? Icons.task_alt_rounded
                : Icons.arrow_forward_rounded,
            label: order.stage.actionLabel,
            onPressed: vm.advanceStage,
          ),
        ],
      ),
    );
  }
}

/// Rider position: arrow pointing in the direction of travel.
class _RiderArrow extends StatelessWidget {
  const _RiderArrow({required this.heading});
  final double heading;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: AppColors.violet.withValues(alpha: 0.6),
            blurRadius: 16,
          ),
        ],
      ),
      padding: const EdgeInsets.all(4),
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppColors.brandGradient,
        ),
        child: Transform.rotate(
          angle: (heading < 0 ? 0 : heading) * pi / 180,
          child: const Icon(
            Icons.navigation_rounded,
            color: Colors.white,
            size: 26,
          ),
        ),
      ),
    );
  }
}

IconData maneuverIcon(NavStep s) {
  if (s.type == 'arrive') return Icons.sports_score_rounded;
  if (s.type.contains('roundabout') || s.type == 'rotary') {
    return s.modifier.contains('left')
        ? Icons.roundabout_left_rounded
        : Icons.roundabout_right_rounded;
  }
  if (s.type == 'fork') {
    return s.modifier.contains('left')
        ? Icons.fork_left_rounded
        : Icons.fork_right_rounded;
  }
  if (s.type == 'merge') return Icons.merge_rounded;
  return switch (s.modifier) {
    'left' => Icons.turn_left_rounded,
    'right' => Icons.turn_right_rounded,
    'slight left' => Icons.turn_slight_left_rounded,
    'slight right' => Icons.turn_slight_right_rounded,
    'sharp left' => Icons.turn_sharp_left_rounded,
    'sharp right' => Icons.turn_sharp_right_rounded,
    'uturn' => Icons.u_turn_left_rounded,
    _ => Icons.straight_rounded,
  };
}
