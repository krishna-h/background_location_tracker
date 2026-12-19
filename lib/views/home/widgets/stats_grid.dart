import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass.dart';
import '../../../viewmodels/tracking_viewmodel.dart';
import 'formatters.dart';

class StatsGrid extends ConsumerStatefulWidget {
  const StatsGrid({super.key});

  @override
  ConsumerState<StatsGrid> createState() => _StatsGridState();
}

class _StatsGridState extends ConsumerState<StatsGrid> {
  Timer? _ticker;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _syncTicker(bool tracking) {
    if (tracking && _ticker == null) {
      _ticker = Timer.periodic(
        const Duration(seconds: 1),
        (_) => setState(() {}),
      );
    } else if (!tracking && _ticker != null) {
      _ticker!.cancel();
      _ticker = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(trackingViewModelProvider);
    _syncTicker(s.isTracking);

    final tiles = [
      _Stat(
        Icons.route_rounded,
        'Distance',
        formatDistance(s.distanceMeters),
        AppColors.violet,
      ),
      _Stat(
        Icons.timer_outlined,
        'Duration',
        formatDuration(s.elapsed),
        AppColors.cyan,
      ),
      _Stat(
        Icons.speed_rounded,
        'Speed',
        '${(s.current?.speedKmh ?? 0).toStringAsFixed(1)} km/h',
        AppColors.pink,
      ),
      _Stat(
        Icons.satellite_alt_rounded,
        'Fixes',
        '${s.points.length}${s.filteredCount > 0 ? '  (−${s.filteredCount})' : ''}',
        AppColors.amber,
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.9,
      padding: EdgeInsets.zero,
      children: [for (final t in tiles) _StatTile(stat: t)],
    );
  }
}

class _Stat {
  const _Stat(this.icon, this.label, this.value, this.color);
  final IconData icon;
  final String label;
  final String value;
  final Color color;
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.stat});
  final _Stat stat;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      padding: const EdgeInsets.all(14),
      borderRadius: 22,
      tint: stat.color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(stat.icon, size: 18, color: stat.color),
              const SizedBox(width: 6),
              Text(
                stat.label,
                style: TextStyle(fontSize: 12, color: context.muted),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              stat.value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: context.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
