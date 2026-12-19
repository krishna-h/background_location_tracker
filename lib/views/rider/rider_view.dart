import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/delivery_order.dart';
import '../../data/models/rider_state.dart';
import '../../viewmodels/navigation_viewmodel.dart';
import '../../viewmodels/rider_viewmodel.dart';
import '../home/widgets/header.dart';
import '../home/widgets/map_card.dart';
import 'widgets/active_order_card.dart';
import 'widgets/offer_card.dart';
import 'widgets/searching_card.dart';
import 'widgets/shift_card.dart';
import 'widgets/today_summary.dart';

class RiderView extends ConsumerWidget {
  const RiderView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(riderViewModelProvider);
    final roadRoute = s.active == null
        ? const <LatLng>[]
        : ref.watch(
            navigationViewModelProvider.select(
              (n) => n.route?.isDirect == false
                  ? n.remainingPoints
                  : const <LatLng>[],
            ),
          );
    final order = s.active ?? s.offer;

    final stops = order == null
        ? const <MapStop>[]
        : [
            MapStop(
              point: order.pickup,
              icon: Icons.storefront_rounded,
              color: AppColors.amber,
              highlighted: order.stage.headingToPickup,
            ),
            MapStop(
              point: order.dropoff,
              icon: Icons.home_rounded,
              color: AppColors.pink,
              highlighted: !order.stage.headingToPickup,
            ),
          ];

    final hasOrder = s.active != null || s.offer != null;
    final Widget body;
    if (s.active != null) {
      body = const ActiveOrderCard();
    } else if (s.offer != null) {
      body = OfferCard(
        key: ValueKey(s.offer!.id),
        order: s.offer!,
        expiresAt: s.offerExpiresAt!,
      );
    } else if (s.isOnline) {
      body = const SearchingCard();
    } else {
      body = const OfflineCard();
    }

    final list = ListView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, s.active != null ? 210 : 120),
      children: [
        const HomeHeader(
          overline: 'Delivery Partner',
          title: 'Rider',
          icon: Icons.delivery_dining_rounded,
        ),
        const SizedBox(height: 18),
        const ShiftCard(),
        // A live order goes on top so Accept / next step is always in reach.
        if (hasOrder) ...[const SizedBox(height: 14), _switcher(s, body)],
        const SizedBox(height: 14),
        MapCard(
          height: 260,
          showUpdateToast: false,
          stops: stops,
          routePoints: roadRoute,
          routeTo: s.active == null || s.active!.stage == OrderStage.delivered
              ? null
              : s.active!.target,
          idleText: s.isOnline
              ? 'Getting your location…'
              : 'Go online to start',
        ),
        if (s.active != null) ...[
          const SizedBox(height: 14),
          const ActiveOrderDetails(),
        ],
        const SizedBox(height: 14),
        const TodaySummary(),
        if (!hasOrder) ...[const SizedBox(height: 14), _switcher(s, body)],
      ],
    );

    if (s.active == null) return list;

    // Pin the next-step button above the nav bar while delivering.
    return Stack(
      children: [
        list,
        Positioned(
          left: 16,
          right: 16,
          bottom: MediaQuery.paddingOf(context).bottom + 84,
          child: const ActiveOrderAction(),
        ),
      ],
    );
  }

  Widget _switcher(RiderState s, Widget body) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 350),
    switchInCurve: Curves.easeOutCubic,
    transitionBuilder: (child, a) => FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.05),
          end: Offset.zero,
        ).animate(a),
        child: child,
      ),
    ),
    child: KeyedSubtree(
      key: ValueKey(
        s.active?.id ?? s.offer?.id ?? (s.isOnline ? 'search' : 'off'),
      ),
      child: body,
    ),
  );
}
