import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/glass.dart';
import '../../data/models/tracking_state.dart';
import '../../viewmodels/tracking_viewmodel.dart';
import 'widgets/flow_card.dart';
import 'widgets/header.dart';
import 'widgets/map_card.dart';
import 'widgets/mode_card.dart';
import 'widgets/stats_grid.dart';
import 'widgets/sync_card.dart';

/// "Tracking" tab: what the background-location engine is doing under the
/// rider flow (the 5-step algorithm, battery mode, server sync).
class TrackingView extends ConsumerWidget {
  const TrackingView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: const [
        HomeHeader(overline: 'Background', title: 'Tracking'),
        SizedBox(height: 18),
        _PermissionBanner(),
        MapCard(idleText: 'Go online on the Rider tab to start'),
        SizedBox(height: 14),
        StatsGrid(),
        SizedBox(height: 14),
        ModeCard(),
        SizedBox(height: 14),
        FlowCard(),
        SizedBox(height: 14),
        SyncCard(),
      ],
    );
  }
}

/// Nudges the rider to grant "Always" so tracking survives the screen off.
class _PermissionBanner extends ConsumerWidget {
  const _PermissionBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(trackingViewModelProvider.select((s) => s.permission));
    if (p == AppLocationPermission.always) return const SizedBox.shrink();
    final vm = ref.read(trackingViewModelProvider.notifier);
    final blocked = p == AppLocationPermission.deniedForever;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassButton(
        expand: true,
        icon: blocked ? Icons.settings_rounded : Icons.shield_moon_rounded,
        label: blocked
            ? 'Location blocked — open Settings'
            : 'Allow background location',
        onPressed: blocked ? vm.openSettings : vm.requestPermission,
      ),
    );
  }
}
