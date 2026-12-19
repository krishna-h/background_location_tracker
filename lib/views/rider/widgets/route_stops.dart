import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/delivery_order.dart';

/// Restaurant → customer, as two connected stops.
class RouteStops extends StatelessWidget {
  const RouteStops({super.key, required this.order, this.activeIndex});

  final DeliveryOrder order;

  /// 0 = restaurant, 1 = customer; null = neither highlighted.
  final int? activeIndex;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _stop(
          context,
          icon: Icons.storefront_rounded,
          color: AppColors.amber,
          title: order.restaurantName,
          subtitle: order.restaurantAddress,
          active: activeIndex == 0,
          done: (activeIndex ?? 0) > 0,
          showLine: true,
        ),
        _stop(
          context,
          icon: Icons.home_rounded,
          color: AppColors.pink,
          title: order.customerName,
          subtitle: order.customerAddress,
          active: activeIndex == 1,
          done: false,
          showLine: false,
        ),
      ],
    );
  }

  Widget _stop(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required bool active,
    required bool done,
    required bool showLine,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? AppColors.green : color,
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: color.withValues(alpha: 0.7),
                            blurRadius: 12,
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  done ? Icons.check_rounded : icon,
                  size: 17,
                  color: Colors.white,
                ),
              ),
              if (showLine)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    color: context.muted.withValues(alpha: 0.3),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: showLine ? 14 : 0, top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                      color: context.onSurface,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: context.muted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
