import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/glass.dart';
import '../../../data/models/delivery_order.dart';
import '../../../viewmodels/rider_viewmodel.dart';
import '../../home/widgets/formatters.dart';
import 'route_stops.dart';

/// A new delivery request with an accept countdown.
class OfferCard extends ConsumerStatefulWidget {
  const OfferCard({super.key, required this.order, required this.expiresAt});

  final DeliveryOrder order;
  final DateTime expiresAt;

  @override
  ConsumerState<OfferCard> createState() => _OfferCardState();
}

class _OfferCardState extends ConsumerState<OfferCard> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    _ticker = Timer.periodic(
      const Duration(milliseconds: 200),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final vm = ref.read(riderViewModelProvider.notifier);
    final total = RiderViewModel.offerTimeout.inMilliseconds;
    final left = widget.expiresAt
        .difference(DateTime.now())
        .inMilliseconds
        .clamp(0, total);

    return GlassContainer(
      tint: AppColors.violet,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'New delivery request',
                      style: TextStyle(fontSize: 13, color: context.muted),
                    ),
                    ShaderMask(
                      shaderCallback: (r) =>
                          AppColors.brandGradient.createShader(r),
                      child: Text(
                        formatMoney(o.payout),
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 56,
                height: 56,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: left / total,
                      strokeWidth: 4,
                      color: left < 10000 ? AppColors.red : AppColors.cyan,
                      backgroundColor: context.muted.withValues(alpha: 0.2),
                    ),
                    Center(
                      child: Text(
                        '${(left / 1000).ceil()}s',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: context.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(
                context,
                Icons.route_rounded,
                '${o.tripKm.toStringAsFixed(1)} km trip',
              ),
              _chip(
                context,
                Icons.receipt_long_rounded,
                '${o.items.length} item${o.items.length == 1 ? '' : 's'}',
              ),
              _chip(
                context,
                o.cashToCollect > 0
                    ? Icons.payments_rounded
                    : Icons.credit_card_rounded,
                o.cashToCollect > 0
                    ? 'Cash ${formatMoney(o.cashToCollect)}'
                    : 'Prepaid',
              ),
            ],
          ),
          const SizedBox(height: 16),
          RouteStops(order: o),
          const SizedBox(height: 16),
          Row(
            children: [
              GlassButton(
                size: GlassButtonSize.large,
                icon: Icons.close_rounded,
                tooltip: 'Decline',
                onPressed: vm.declineOffer,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GlassButton(
                  size: GlassButtonSize.large,
                  expand: true,
                  gradient: AppColors.brandGradient,
                  icon: Icons.check_rounded,
                  label: 'Accept order',
                  onPressed: vm.acceptOffer,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      color: context.onSurface.withValues(alpha: 0.07),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: context.muted),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: context.onSurface,
          ),
        ),
      ],
    ),
  );
}
