import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/glass.dart';
import '../../data/models/delivery_order.dart';
import '../../viewmodels/rider_viewmodel.dart';
import '../home/widgets/formatters.dart';
import '../home/widgets/header.dart';

class HistoryView extends ConsumerWidget {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(riderViewModelProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        const HomeHeader(
          overline: 'Your deliveries',
          title: 'History',
          icon: Icons.receipt_long_rounded,
        ),
        const SizedBox(height: 18),
        GlassContainer(
          tint: AppColors.green,
          child: Row(
            children: [
              _total(context, formatMoney(s.todayEarnings), 'Today'),
              _total(context, formatMoney(s.totalEarnings), 'All time'),
              _total(context, formatMoney(s.todayCash), 'Cash today'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (s.history.isEmpty)
          GlassContainer(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  size: 40,
                  color: context.muted,
                ),
                const SizedBox(height: 10),
                Text(
                  'No deliveries yet',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: context.onSurface,
                  ),
                ),
                Text(
                  'Completed orders will appear here.',
                  style: TextStyle(fontSize: 13, color: context.muted),
                ),
              ],
            ),
          )
        else ...[
          for (final o in s.history)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _HistoryTile(order: o),
            ),
          const SizedBox(height: 4),
          Center(
            child: GlassButton(
              size: GlassButtonSize.small,
              icon: Icons.delete_outline_rounded,
              label: 'Clear history',
              onPressed: () => _confirmClear(context, ref),
            ),
          ),
        ],
      ],
    );
  }

  Widget _total(BuildContext context, String value, String label) => Expanded(
    child: Column(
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
    ),
  );

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Clear history?'),
        content: const Text(
          'This removes all saved deliveries from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(riderViewModelProvider.notifier).clearHistory();
    }
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.order});
  final DeliveryOrder order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final t = o.deliveredAt!;
    final mins = o.deliveryTime?.inMinutes;

    return GlassContainer(
      padding: const EdgeInsets.all(14),
      borderRadius: 20,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: AppColors.brandGradient,
            ),
            child: const Icon(Icons.check_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${o.restaurantName} → ${o.customerName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: context.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${t.day}/${t.month} ${formatClock(t).substring(0, 5)} · '
                  '${o.tripKm.toStringAsFixed(1)} km'
                  '${mins == null ? '' : ' · $mins min'}'
                  '${o.cashToCollect > 0 ? ' · Cash' : ''}',
                  style: TextStyle(fontSize: 12, color: context.muted),
                ),
              ],
            ),
          ),
          Text(
            '+${formatMoney(o.payout)}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.green,
            ),
          ),
        ],
      ),
    );
  }
}
