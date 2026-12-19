import 'dart:async';

import 'package:background_location_tracker/core/providers/providers.dart';
import 'package:background_location_tracker/data/models/delivery_order.dart';
import 'package:background_location_tracker/data/models/location_point.dart';
import 'package:background_location_tracker/data/models/tracking_mode.dart';
import 'package:background_location_tracker/data/models/tracking_state.dart';
import 'package:background_location_tracker/data/repositories/location_repository.dart';
import 'package:background_location_tracker/data/repositories/order_repository.dart';
import 'package:background_location_tracker/data/services/location_service.dart';
import 'package:background_location_tracker/viewmodels/rider_viewmodel.dart';
import 'package:background_location_tracker/viewmodels/tracking_viewmodel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

const start = LatLng(12.9716, 77.5946);
const pickup = LatLng(12.9800, 77.5946); // ~930 m north
const dropoff = LatLng(12.9800, 77.6100);

class FakeLocationService extends LocationService {
  final controller = StreamController<LocationPoint>.broadcast();

  @override
  Future<bool> isServiceEnabled() async => true;
  @override
  Future<AppLocationPermission> checkPermission() async =>
      AppLocationPermission.always;
  @override
  Future<AppLocationPermission> requestPermission() async =>
      AppLocationPermission.always;
  @override
  Stream<LocationPoint> positionStream(TrackingMode mode) => controller.stream;
}

class FakeOrderApi implements OrderApi {
  @override
  Future<DeliveryOrder> nextOffer(LatLng near) async => DeliveryOrder(
    id: 'ORD-1',
    restaurantName: 'Test Kitchen',
    restaurantAddress: '1 Test St',
    pickup: pickup,
    customerName: 'Test',
    customerPhone: '+910000000000',
    customerAddress: '2 Test St',
    dropoff: dropoff,
    items: const ['Item'],
    payout: 50,
    tripKm: 1.7,
    createdAt: DateTime(2026),
  );
  @override
  Future<void> accept(String orderId) async {}
  @override
  Future<void> decline(String orderId) async {}
  @override
  Future<void> updateStage(String orderId, OrderStage stage) async {}
}

class RecordingLocationApi implements LocationApi {
  final batches = <List<Map<String, Object?>>>[];
  @override
  Future<void> uploadBatch(List<Map<String, Object?>> batch) async =>
      batches.add(batch);
}

LocationPoint at(LatLng p) => LocationPoint(
  latitude: p.latitude,
  longitude: p.longitude,
  accuracy: 5,
  speed: 6,
  heading: 0,
  altitude: 0,
  timestamp: DateTime.now(),
);

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  late ProviderContainer container;
  late FakeLocationService location;
  late RecordingLocationApi uploads;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    location = FakeLocationService();
    uploads = RecordingLocationApi();
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        locationServiceProvider.overrideWithValue(location),
        locationApiProvider.overrideWithValue(uploads),
        orderApiProvider.overrideWithValue(FakeOrderApi()),
      ],
    );
    // Keep the view models alive like the UI would.
    container.listen(riderViewModelProvider, (_, _) {});
    container.listen(trackingViewModelProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  RiderViewModel vm() => container.read(riderViewModelProvider.notifier);
  void emit(LatLng p) => location.controller.add(at(p));

  test('full delivery: offer, auto-arrival, delivered, history', () async {
    await vm().goOnline();
    emit(start);
    await settle();

    var s = container.read(riderViewModelProvider);
    expect(s.isOnline, isTrue);
    expect(s.offer?.id, 'ORD-1');
    expect(
      container.read(trackingViewModelProvider).mode,
      TrackingMode.balanced,
    );

    await vm().acceptOffer();
    s = container.read(riderViewModelProvider);
    expect(s.active?.stage, OrderStage.toPickup);
    expect(s.distanceToTarget, closeTo(934, 20));
    expect(
      container.read(trackingViewModelProvider).mode,
      TrackingMode.highAccuracy,
    );

    // Still far away: no arrival.
    emit(const LatLng(12.9760, 77.5946));
    await settle();
    expect(
      container.read(riderViewModelProvider).active?.stage,
      OrderStage.toPickup,
    );

    // Within 60 m of the restaurant: auto-arrived.
    emit(const LatLng(12.97975, 77.5946));
    await settle();
    expect(
      container.read(riderViewModelProvider).active?.stage,
      OrderStage.atPickup,
    );

    await vm().advanceStage(); // picked up
    expect(
      container.read(riderViewModelProvider).active?.stage,
      OrderStage.toDropoff,
    );

    emit(dropoff);
    await settle();
    expect(
      container.read(riderViewModelProvider).active?.stage,
      OrderStage.atDropoff,
    );

    await vm().advanceStage(); // delivered
    s = container.read(riderViewModelProvider);
    expect(s.active, isNull);
    expect(s.history.single.id, 'ORD-1');
    expect(s.todayEarnings, 50);
    expect(
      container.read(trackingViewModelProvider).mode,
      TrackingMode.balanced,
    );

    // Uploaded points carried the order id while on delivery.
    await container.read(trackingViewModelProvider.notifier).syncNow();
    final sent = uploads.batches.expand((b) => b).toList();
    expect(sent.any((p) => p['orderId'] == 'ORD-1'), isTrue);
    expect(sent.every((p) => p['riderId'] == RiderViewModel.riderId), isTrue);
  });

  test('cannot go offline during a delivery', () async {
    await vm().goOnline();
    emit(start);
    await settle();
    await vm().acceptOffer();

    await vm().goOffline();
    expect(container.read(riderViewModelProvider).isOnline, isTrue);
  });

  /// Simulates closing the app and opening it again with the same storage.
  Future<ProviderContainer> relaunch() async {
    final prefs = await SharedPreferences.getInstance();
    container.dispose();
    location = FakeLocationService();
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        locationServiceProvider.overrideWithValue(location),
        locationApiProvider.overrideWithValue(RecordingLocationApi()),
        orderApiProvider.overrideWithValue(FakeOrderApi()),
      ],
    );
    c.listen(riderViewModelProvider, (_, _) {});
    c.listen(trackingViewModelProvider, (_, _) {});
    container = c; // so tearDown disposes it
    return c;
  }

  test('a delivery in progress survives an app restart', () async {
    await vm().goOnline();
    emit(start);
    await settle();
    await vm().acceptOffer();
    await vm().advanceStage(); // at restaurant
    await vm().advanceStage(); // picked up
    final shift = container.read(riderViewModelProvider).shiftStartedAt;

    final c = await relaunch();
    var s = c.read(riderViewModelProvider);
    expect(s.active?.id, 'ORD-1');
    expect(s.active?.stage, OrderStage.toDropoff);
    expect(s.active?.pickedUpAt, isNotNull);

    await settle(); // resume runs right after launch
    s = c.read(riderViewModelProvider);
    expect(s.isOnline, isTrue);
    expect(s.shiftStartedAt, shift);
    expect(c.read(trackingViewModelProvider).isTracking, isTrue);
    expect(c.read(trackingViewModelProvider).mode, TrackingMode.highAccuracy);
    expect(s.offer, isNull); // no new offers mid-delivery

    // Finishing it clears the saved order.
    await c.read(riderViewModelProvider.notifier).advanceStage();
    await c.read(riderViewModelProvider.notifier).advanceStage();
    expect(c.read(riderViewModelProvider).history.single.id, 'ORD-1');
    final again = await relaunch();
    expect(again.read(riderViewModelProvider).active, isNull);
  });

  test('without a delivery, a restart starts offline', () async {
    await vm().goOnline();
    emit(start);
    await settle();
    final c = await relaunch();
    await settle();
    expect(c.read(riderViewModelProvider).isOnline, isFalse);
    expect(c.read(trackingViewModelProvider).isTracking, isFalse);
  });

  test('declining an offer fetches the next one', () async {
    await vm().goOnline();
    emit(start);
    await settle();
    await vm().declineOffer();
    await settle();
    expect(container.read(riderViewModelProvider).offer, isNotNull);
  });
}
