import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass.dart';
import '../../../viewmodels/rider_viewmodel.dart';
import '../../../viewmodels/tracking_viewmodel.dart';
import '../../home/widgets/formatters.dart';

/// Today's earnings, deliveries and distance ridden this shift.
class TodaySummary extends ConsumerWidget {
  const TodaySummary({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rider = ref.watch(riderViewModelProvider);
    final km = ref.watch(
      trackingViewModelProvider.select((s) => s.distanceMeters),
    );

    return Row(
      children: [
        _tile(
          context,
          Icons.account_balance_wallet_rounded,
          'Earned today',
          formatMoney(rider.todayEarnings),
          AppColors.green,
        ),
        const SizedBox(width: 10),
        _tile(
          context,
          Icons.shopping_bag_rounded,
          'Deliveries',
          '${rider.today.length}',
          AppColors.violet,
        ),
        const SizedBox(width: 10),
        _tile(
          context,
          Icons.two_wheeler_rounded,
          'Ridden',
          formatDistance(km),
          AppColors.cyan,
        ),
      ],
    );
  }

  Widget _tile(
    BuildContext context,
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Expanded(
      child: GlassContainer(
        padding: const EdgeInsets.all(12),
        borderRadius: 20,
        tint: color,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: context.onSurface,
                ),
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: context.muted),
            ),
          ],
        ),
      ),
    );
  }
}
