import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../core/providers/providers.dart';
import '../data/models/delivery_order.dart';
import '../data/models/location_point.dart';
import '../data/models/rider_state.dart';
import '../data/models/tracking_mode.dart';
import '../data/repositories/order_repository.dart';
import 'tracking_viewmodel.dart';

final riderViewModelProvider = NotifierProvider<RiderViewModel, RiderState>(
  RiderViewModel.new,
);

/// Delivery-rider flow on top of background tracking:
/// go online → receive offer → accept → pickup → drop-off → delivered.
class RiderViewModel extends Notifier<RiderState> {
  static const riderId = 'RIDER-001';
  static const offerTimeout = Duration(seconds: 30);

  /// Within this many meters of a stop, the rider is marked as arrived.
  static const double arrivalRadius = 60;

  /// Used to search for offers before the first GPS fix arrives.
  static const _fallbackLocation = LatLng(12.9716, 77.5946);

  late OrderRepository _orders;
  Timer? _offerTimer;

  /// Bumped to invalidate an in-flight offer search.
  int _searchToken = 0;

  TrackingViewModel get _tracking =>
      ref.read(trackingViewModelProvider.notifier);

  @override
  RiderState build() {
    _orders = ref.watch(orderRepositoryProvider);
    ref.listen(trackingViewModelProvider.select((s) => s.current), (_, p) {
      if (p != null) _onLocation(p);
    });
    ref.onDispose(() => _offerTimer?.cancel());

    // Resume a delivery that was in progress when the app was closed.
    final active = _orders.loadActive();
    if (active != null) Future.microtask(goOnline);
    return RiderState(
      history: _orders.loadHistory(),
      active: active,
      shiftStartedAt: active == null ? null : _orders.loadShiftStart(),
    );
  }

  // ── Shift ──────────────────────────────────────────────────────────────
  Future<void> toggleOnline() => state.isOnline ? goOffline() : goOnline();

  Future<void> goOnline() async {
    if (state.isOnline || state.isGoingOnline) return;
    state = state.copyWith(isGoingOnline: true);

    final resuming = state.active;
    // Idle: save battery. Mid-delivery: be precise.
    _tracking.setMode(
      resuming == null ? TrackingMode.balanced : TrackingMode.highAccuracy,
    );
    await _tracking.start();
    if (!ref.mounted) return;

    if (!ref.read(trackingViewModelProvider).isTracking) {
      state = state.copyWith(
        isGoingOnline: false,
        message: () => resuming == null
            ? 'Location is required to go online.'
            : 'Turn on location to continue delivery ${resuming.id}.',
      );
      return;
    }
    state = state.copyWith(
      isOnline: true,
      isGoingOnline: false,
      shiftStartedAt: () => state.shiftStartedAt ?? DateTime.now(),
      message: () => resuming == null
          ? "You're online. Looking for orders nearby…"
          : 'Resumed delivery ${resuming.id}: ${resuming.stage.title.toLowerCase()}.',
    );
    unawaited(_orders.saveShiftStart(state.shiftStartedAt));
    _syncTags();
    _updateDistance();
    _searchForOffer(); // no-op while a delivery is active
  }

  Future<void> goOffline() async {
    if (state.active != null) {
      state = state.copyWith(
        message: () => 'Finish your current delivery before going offline.',
      );
      return;
    }
    _searchToken++;
    _offerTimer?.cancel();
    final pending = state.offer;
    state = state.copyWith(
      isOnline: false,
      offer: () => null,
      offerExpiresAt: () => null,
      shiftStartedAt: () => null,
      message: () => "You're offline.",
    );
    unawaited(_orders.saveShiftStart(null));
    _syncTags();
    if (pending != null) unawaited(_orders.decline(pending.id));
    await _tracking.stop();
  }

  // ── Offers ─────────────────────────────────────────────────────────────
  Future<void> _searchForOffer() async {
    if (!state.isOnline || state.active != null || state.offer != null) return;
    final token = ++_searchToken;
    final p = ref.read(trackingViewModelProvider).current;
    final near = p == null
        ? _fallbackLocation
        : LatLng(p.latitude, p.longitude);

    final DeliveryOrder offer;
    try {
      offer = await _orders.nextOffer(near);
    } catch (e) {
      if (ref.mounted && token == _searchToken) {
        state = state.copyWith(message: () => 'Could not fetch orders: $e');
      }
      return;
    }
    if (!ref.mounted ||
        token != _searchToken ||
        !state.isOnline ||
        state.active != null) {
      return;
    }

    state = state.copyWith(
      offer: () => offer,
      offerExpiresAt: () => DateTime.now().add(offerTimeout),
    );
    _offerTimer?.cancel();
    _offerTimer = Timer(offerTimeout, () => declineOffer(expired: true));
  }

  Future<void> acceptOffer() async {
    final offer = state.offer;
    if (offer == null) return;
    _offerTimer?.cancel();

    final order = offer.copyWith(acceptedAt: DateTime.now());
    state = state.copyWith(
      offer: () => null,
      offerExpiresAt: () => null,
      active: () => order,
    );
    _tracking.setMode(TrackingMode.highAccuracy); // on a job: be precise
    _syncTags();
    _updateDistance();
    await _orders.saveActive(order);
    await _orders.accept(order.id);
  }

  Future<void> declineOffer({bool expired = false}) async {
    final offer = state.offer;
    if (offer == null) return;
    _offerTimer?.cancel();
    state = state.copyWith(
      offer: () => null,
      offerExpiresAt: () => null,
      message: () => expired ? 'Offer expired.' : 'Offer declined.',
    );
    await _orders.decline(offer.id);
    if (ref.mounted) _searchForOffer();
  }

  // ── Delivery stages ────────────────────────────────────────────────────
  Future<void> advanceStage() async {
    final order = state.active;
    final next = order?.stage.next;
    if (order == null || next == null) return;

    final now = DateTime.now();
    if (next == OrderStage.delivered) {
      final done = order.copyWith(stage: next, deliveredAt: now);
      final history = [done, ...state.history];
      final cash = done.cashToCollect > 0
          ? ' Collect ₹${done.cashToCollect.toStringAsFixed(0)} cash.'
          : '';
      state = state.copyWith(
        active: () => null,
        distanceToTarget: () => null,
        history: history,
        message: () =>
            'Delivered! +₹${done.payout.toStringAsFixed(0)} earned.$cash',
      );
      _tracking.setMode(TrackingMode.balanced);
      _syncTags();
      await _orders.saveActive(null);
      await _orders.saveHistory(history);
      await _orders.updateStage(done.id, next);
      if (ref.mounted) _searchForOffer();
      return;
    }

    final updated = order.copyWith(
      stage: next,
      pickedUpAt: next == OrderStage.toDropoff ? now : null,
    );
    state = state.copyWith(active: () => updated);
    unawaited(_orders.saveActive(updated));
    _syncTags();
    _updateDistance();
    await _orders.updateStage(updated.id, next);
  }

  // ── Location ───────────────────────────────────────────────────────────
  void _onLocation(LocationPoint p) {
    state = state.copyWith(speed: p.speed);
    _updateDistance();

    // Geofence: auto-mark arrival when close enough.
    final order = state.active;
    final d = state.distanceToTarget;
    if (order == null || d == null || d > arrivalRadius) return;
    if (order.stage == OrderStage.toPickup ||
        order.stage == OrderStage.toDropoff) {
      advanceStage();
      state = state.copyWith(
        message: () => order.stage == OrderStage.toPickup
            ? 'Arrived at ${order.restaurantName}.'
            : 'Arrived at ${order.customerName}\'s location.',
      );
    }
  }

  void _updateDistance() {
    final order = state.active;
    final p = ref.read(trackingViewModelProvider).current;
    if (order == null || p == null) return;
    final d = const Distance().as(
      LengthUnit.Meter,
      LatLng(p.latitude, p.longitude),
      order.target,
    );
    state = state.copyWith(distanceToTarget: () => d);
  }

  /// Every uploaded location says who, which order and which stage.
  void _syncTags() => _tracking.setUploadTags({
    'riderId': riderId,
    'status': !state.isOnline
        ? 'offline'
        : state.active == null
        ? 'available'
        : 'on_delivery',
    'orderId': state.active?.id,
    'stage': state.active?.stage.name,
  });

  // ── Hand-offs ──────────────────────────────────────────────────────────
  Future<void> navigateToTarget() async {
    final order = state.active;
    if (order == null) return;
    final ok = await ref.read(launcherServiceProvider).navigateTo(order.target);
    if (!ok && ref.mounted) {
      state = state.copyWith(message: () => 'Could not open maps.');
    }
  }

  Future<void> callCustomer() async {
    final order = state.active;
    if (order == null) return;
    final ok = await ref
        .read(launcherServiceProvider)
        .call(order.customerPhone);
    if (!ok && ref.mounted) {
      state = state.copyWith(message: () => 'Calling is not available here.');
    }
  }

  Future<void> clearHistory() async {
    state = state.copyWith(history: const []);
    await _orders.saveHistory(const []);
  }

  void dismissMessage() => state = state.copyWith(message: () => null);
}
