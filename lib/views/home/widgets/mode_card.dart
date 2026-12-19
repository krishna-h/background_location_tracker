import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass.dart';
import '../../../data/models/tracking_mode.dart';
import '../../../viewmodels/tracking_viewmodel.dart';
import 'section_title.dart';

/// Step 5 — battery usage and tracking interval.
class ModeCard extends ConsumerWidget {
  const ModeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(trackingViewModelProvider.select((s) => s.mode));

    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(
            icon: Icons.battery_charging_full_rounded,
            title: 'Battery & Interval',
          ),
          const SizedBox(height: 12),
          GlassSegmented<TrackingMode>(
            values: TrackingMode.values,
            selected: mode,
            onChanged: ref.read(trackingViewModelProvider.notifier).setMode,
            labelOf: (m) => m.label,
            iconOf: (m) => switch (m) {
              TrackingMode.highAccuracy => Icons.gps_fixed_rounded,
              TrackingMode.balanced => Icons.balance_rounded,
              TrackingMode.batterySaver => Icons.eco_rounded,
            },
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              mode.description,
              key: ValueKey(mode),
              style: TextStyle(
                fontSize: 13,
                color: context.muted,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
