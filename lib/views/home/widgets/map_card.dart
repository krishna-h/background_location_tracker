import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass.dart';
import '../../../data/models/tracking_state.dart';
import '../../../viewmodels/tracking_viewmodel.dart';

/// A labelled pin on the map (restaurant, customer…).
class MapStop {
  const MapStop({
    required this.point,
    required this.icon,
    required this.color,
    this.highlighted = false,
  });

  final LatLng point;
  final IconData icon;
  final Color color;
  final bool highlighted;
}

class MapCard extends ConsumerStatefulWidget {
  const MapCard({
    super.key,
    this.stops = const [],
    this.routeTo,
    this.routePoints = const [],
    this.height = 300,
    this.showUpdateToast = true,
    this.idleText = 'Go online to start tracking',
  });

  final List<MapStop> stops;

  /// Draws a dashed line from the rider to this point.
  final LatLng? routeTo;

  /// Road route to draw (wins over the dashed [routeTo] line).
  final List<LatLng> routePoints;
  final double height;
  final bool showUpdateToast;
  final String idleText;

  @override
  ConsumerState<MapCard> createState() => _MapCardState();
}

class _MapCardState extends ConsumerState<MapCard> {
  final _controller = MapController();
  bool _ready = false;
  bool _follow = true;

  /// Follows the rider; with stops on the map, fits rider + stops in view.
  void _recenter(TrackingState s) {
    final p = s.current;
    if (!_ready || p == null) return;
    final me = LatLng(p.latitude, p.longitude);
    if (widget.stops.isEmpty) {
      _controller.move(me, 16);
      return;
    }
    _controller.fitCamera(
      CameraFit.coordinates(
        coordinates: [me, for (final s in widget.stops) s.point],
        padding: const EdgeInsets.fromLTRB(40, 80, 40, 40),
        maxZoom: 17,
      ),
    );
  }

  @override
  void didUpdateWidget(MapCard old) {
    super.didUpdateWidget(old);
    final changed =
        old.stops.length != widget.stops.length ||
        old.routeTo != widget.routeTo;
    if (changed && _follow) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _recenter(ref.read(trackingViewModelProvider)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trackingViewModelProvider);
    ref.listen(trackingViewModelProvider.select((s) => s.current), (_, next) {
      if (_follow && next != null) {
        _recenter(ref.read(trackingViewModelProvider));
      }
    });

    final dark = context.isDark;
    final trail = [
      for (final p in state.points) LatLng(p.latitude, p.longitude),
    ];
    final current = trail.isEmpty ? null : trail.last;

    return GlassContainer(
      padding: const EdgeInsets.all(6),
      borderRadius: 28,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: widget.height,
          child: Stack(
            children: [
              FlutterMap(
                mapController: _controller,
                options: MapOptions(
                  initialCenter: current ?? const LatLng(20, 0),
                  initialZoom: current == null ? 2 : 16,
                  onMapReady: () {
                    _ready = true;
                    _recenter(state);
                  },
                  onPositionChanged: (_, hasGesture) {
                    if (hasGesture && _follow) setState(() => _follow = false);
                  },
                ),
                children: [
                  TileLayer(
                    // OpenStreetMap tiles; inverted to a dark style in dark mode.
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    tileBuilder: dark ? darkModeTileBuilder : null,
                    userAgentPackageName:
                        'com.example.background_location_tracker',
                  ),
                  if (trail.length > 1)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: trail,
                          strokeWidth: 5,
                          gradientColors: const [
                            AppColors.cyan,
                            AppColors.violet,
                          ],
                          borderStrokeWidth: 2,
                          borderColor: Colors.white.withValues(alpha: 0.6),
                        ),
                      ],
                    ),
                  if (widget.routePoints.length > 1)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: widget.routePoints,
                          strokeWidth: 5,
                          color: AppColors.amber,
                          borderStrokeWidth: 2,
                          borderColor: Colors.white.withValues(alpha: 0.8),
                        ),
                      ],
                    )
                  else if (widget.routeTo != null && current != null)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: [current, widget.routeTo!],
                          strokeWidth: 3,
                          color: AppColors.amber,
                          pattern: StrokePattern.dashed(
                            segments: const [10, 8],
                          ),
                        ),
                      ],
                    ),
                  if (widget.stops.isNotEmpty)
                    MarkerLayer(
                      markers: [
                        for (final stop in widget.stops)
                          Marker(
                            point: stop.point,
                            width: 44,
                            height: 52,
                            alignment: Alignment.topCenter,
                            child: StopPin(stop: stop),
                          ),
                      ],
                    ),
                  if (current != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: current,
                          width: 60,
                          height: 60,
                          child: _PulsingDot(active: state.isTracking),
                        ),
                      ],
                    ),
                ],
              ),

              // Status chip.
              Positioned(top: 12, left: 12, child: _StatusChip(state: state)),

              // Recenter.
              Positioned(
                top: 12,
                right: 12,
                child: GlassButton(
                  size: GlassButtonSize.small,
                  icon: _follow
                      ? Icons.my_location_rounded
                      : Icons.location_searching_rounded,
                  tooltip: 'Follow my location',
                  onPressed: current == null
                      ? null
                      : () {
                          setState(() => _follow = true);
                          _recenter(state);
                        },
                ),
              ),

              // "Location updated (in background)" toast.
              if (widget.showUpdateToast && state.current != null)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 22,
                  child: _LastUpdateToast(state: state),
                ),

              if (current == null)
                Positioned.fill(
                  child: Center(
                    child: GlassContainer(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      borderRadius: 18,
                      child: Text(
                        widget.idleText,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: context.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),

              Positioned(
                right: 8,
                bottom: 4,
                child: Text(
                  '© OpenStreetMap contributors',
                  style: TextStyle(fontSize: 9, color: context.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.state});
  final TrackingState state;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (state.status) {
      TrackingStatus.tracking => ('Tracking…', AppColors.green),
      TrackingStatus.starting => ('Starting…', AppColors.amber),
      TrackingStatus.error => ('Error', AppColors.red),
      TrackingStatus.idle => ('Idle', context.muted),
    };
    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      borderRadius: 14,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: color, blurRadius: 8)],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: context.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _LastUpdateToast extends StatelessWidget {
  const _LastUpdateToast({required this.state});
  final TrackingState state;

  @override
  Widget build(BuildContext context) {
    final p = state.current!;
    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      borderRadius: 18,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.location_on_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  state.isTracking
                      ? 'Location updated (in background)'
                      : 'Last known location',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: context.onSurface,
                  ),
                ),
                Text(
                  '${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}  ·  ±${p.accuracy.toStringAsFixed(0)} m',
                  style: TextStyle(fontSize: 11, color: context.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PulsingDot extends StatefulWidget {
  const _PulsingDot({required this.active});
  final bool active;

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _c.repeat();
  }

  @override
  void didUpdateWidget(_PulsingDot old) {
    super.didUpdateWidget(old);
    if (widget.active && !_c.isAnimating) _c.repeat();
    if (!widget.active) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Stack(
        alignment: Alignment.center,
        children: [
          if (widget.active)
            Container(
              width: 20 + 40 * _c.value,
              height: 20 + 40 * _c.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.violet.withValues(
                  alpha: 0.35 * (1 - _c.value),
                ),
              ),
            ),
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.violet,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: AppColors.violet.withValues(alpha: 0.6),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class StopPin extends StatelessWidget {
  const StopPin({super.key, required this.stop});
  final MapStop stop;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: stop.highlighted ? 1 : 0.8,
      duration: const Duration(milliseconds: 300),
      alignment: Alignment.bottomCenter,
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: stop.color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: stop.color.withValues(alpha: 0.6),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Icon(stop.icon, color: Colors.white, size: 18),
          ),
          Container(width: 3, height: 12, color: stop.color),
        ],
      ),
    );
  }
}
