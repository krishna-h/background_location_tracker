import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass.dart';
import '../../../data/models/delivery_order.dart';
import '../../../viewmodels/navigation_viewmodel.dart';
import '../../../viewmodels/rider_viewmodel.dart';
import '../../home/widgets/formatters.dart';
import '../../navigation/navigation_view.dart';
import 'route_stops.dart';

/// The order in progress: stage, distance/ETA, actions.
class ActiveOrderCard extends ConsumerWidget {
  const ActiveOrderCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(riderViewModelProvider);
    final o = s.active!;
    final vm = ref.read(riderViewModelProvider.notifier);
    final toPickup = o.stage.headingToPickup;
    final atStop =
        o.stage == OrderStage.atPickup || o.stage == OrderStage.atDropoff;

    // Road distance/ETA from the shared route (same one the map page uses);
    // straight-line until it arrives or if routing is unavailable.
    final nav = ref.watch(navigationViewModelProvider);
    final byRoad = nav.route != null && !nav.route!.isDirect;
    final meters = byRoad ? nav.remainingMeters : s.distanceToTarget;
    final eta = byRoad
        ? ((nav.remainingSeconds ?? 0) / 60).ceil()
        : s.etaMinutes;
    final distanceLabel = byRoad
        ? 'By road'
        : nav.loading
        ? 'Direct · routing…'
        : 'Direct distance';

    // Next stop + ETA.
    return GlassContainer(
      tint: toPickup ? AppColors.amber : AppColors.pink,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StageBadge(stage: o.stage),
              const Spacer(),
              Text(o.id, style: TextStyle(fontSize: 12, color: context.muted)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _metric(
                  context,
                  atStop ? 'Arrived' : formatDistance(meters ?? 0),
                  atStop
                      ? (toPickup ? 'At restaurant' : 'At customer')
                      : distanceLabel,
                ),
              ),
              Expanded(
                child: _metric(context, atStop ? '—' : formatEta(eta), 'ETA'),
              ),
              Expanded(
                child: _metric(context, formatMoney(o.payout), 'You earn'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GlassButton(
                  expand: true,
                  icon: Icons.navigation_rounded,
                  label: 'Navigate',
                  onPressed: () =>
                      Navigator.of(context).push(NavigationView.route()),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GlassButton(
                  expand: true,
                  icon: Icons.call_rounded,
                  label: 'Call',
                  onPressed: vm.callCustomer,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metric(BuildContext context, String value, String label) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: context.onSurface,
          ),
        ),
      ),
      Text(label, style: TextStyle(fontSize: 12, color: context.muted)),
    ],
  );
}

class _StageBadge extends StatelessWidget {
  const _StageBadge({required this.stage});
  final OrderStage stage;

  @override
  Widget build(BuildContext context) {
    final steps = OrderStage.values.length - 1;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            gradient: AppColors.brandGradient,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            stage.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        for (var i = 0; i < steps; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.only(right: 4),
            width: i == stage.index ? 18 : 8,
            height: 6,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              color: i <= stage.index
                  ? AppColors.cyan
                  : context.muted.withValues(alpha: 0.3),
            ),
          ),
      ],
    );
  }
}

class ActiveOrderAction extends ConsumerWidget {
  const ActiveOrderAction({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(riderViewModelProvider);
    if (state.active == null) return const SizedBox.shrink();
    final stage = state.active!.stage;
    final isFinal = stage == OrderStage.atDropoff;
    final near = (state.distanceToTarget ?? double.infinity) <= 300;
    final moving =
        stage == OrderStage.toPickup || stage == OrderStage.toDropoff;

    return GlassContainer(
      padding: const EdgeInsets.all(8),
      borderRadius: 26,
      child: Column(
        children: [
          if (moving && !near)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
              child: Text(
                'Arrival is detected automatically within '
                '${RiderViewModel.arrivalRadius.toStringAsFixed(0)} m.',
                style: TextStyle(fontSize: 12, color: context.muted),
              ),
            ),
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
            label: stage.actionLabel,
            onPressed: ref.read(riderViewModelProvider.notifier).advanceStage,
          ),
        ],
      ),
    );
  }
}

/// Pickup → drop-off stops, items and cash to collect.
class ActiveOrderDetails extends ConsumerWidget {
  const ActiveOrderDetails({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final o = ref.watch(riderViewModelProvider.select((s) => s.active));
    if (o == null) return const SizedBox.shrink();
    final toPickup = o.stage.headingToPickup;

    return Column(
      children: [
        // Route + items.
        GlassContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RouteStops(order: o, activeIndex: toPickup ? 0 : 1),
              const SizedBox(height: 14),
              Divider(color: context.muted.withValues(alpha: 0.2), height: 1),
              const SizedBox(height: 12),
              for (final item in o.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Icon(
                        Icons.fastfood_rounded,
                        size: 15,
                        color: context.muted,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        item,
                        style: TextStyle(
                          fontSize: 13,
                          color: context.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              if (o.cashToCollect > 0) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: AppColors.amber.withValues(alpha: 0.15),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.payments_rounded,
                        color: AppColors.amber,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Collect ${formatMoney(o.cashToCollect)} cash on delivery',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: context.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
