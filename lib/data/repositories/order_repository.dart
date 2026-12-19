import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/delivery_order.dart';

/// The dispatch backend. Replace [MockOrderApi] with your real API
/// (REST polling, WebSocket or push notifications for new offers).
abstract interface class OrderApi {
  /// Waits for the next order offered to a rider near [near].
  Future<DeliveryOrder> nextOffer(LatLng near);
  Future<void> accept(String orderId);
  Future<void> decline(String orderId);
  Future<void> updateStage(String orderId, OrderStage stage);
}

/// Generates realistic-looking orders around the rider for demos & testing.
class MockOrderApi implements OrderApi {
  MockOrderApi({Random? random}) : _rng = random ?? Random();

  final Random _rng;
  static const _distance = Distance();

  static const _restaurants = [
    (
      'Spice Garden Kitchen',
      ['Paneer Butter Masala', 'Garlic Naan x2', 'Jeera Rice'],
    ),
    ('Burger Hub', ['Double Cheese Burger', 'Peri-Peri Fries', 'Cold Coffee']),
    ('Biryani House', ['Chicken Dum Biryani', 'Raita', 'Gulab Jamun x2']),
    ('Pizza Point', ['Farmhouse Pizza (M)', 'Garlic Bread', 'Coke 500ml']),
    ('Wok & Roll', ['Veg Hakka Noodles', 'Chilli Paneer', 'Spring Rolls']),
    ('Dosa Corner', ['Masala Dosa x2', 'Filter Coffee', 'Medu Vada']),
  ];
  static const _customers = [
    'Aarav',
    'Priya',
    'Rohan',
    'Sneha',
    'Kabir',
    'Ananya',
  ];
  static const _streets = [
    'MG Road',
    'Park Street',
    'Lake View Road',
    'Station Road',
    'Hill Crest Avenue',
    'Green Park Lane',
  ];

  @override
  Future<DeliveryOrder> nextOffer(LatLng near) async {
    await Future<void>.delayed(Duration(seconds: 4 + _rng.nextInt(5)));

    final pickup = _offset(near, 300 + _rng.nextDouble() * 900);
    final dropoff = _offset(pickup, 1200 + _rng.nextDouble() * 2800);
    final tripKm = _distance.as(LengthUnit.Meter, pickup, dropoff) / 1000;
    final (name, menu) = _restaurants[_rng.nextInt(_restaurants.length)];
    final items = (List.of(
      menu,
    )..shuffle(_rng)).take(1 + _rng.nextInt(menu.length)).toList();
    final payout = (25 + tripKm * 8 + _rng.nextInt(10)).roundToDouble();
    final cod = _rng.nextBool() ? (150 + _rng.nextInt(450)).toDouble() : 0.0;

    return DeliveryOrder(
      id: 'ORD-${10000 + _rng.nextInt(89999)}',
      restaurantName: name,
      restaurantAddress:
          '${1 + _rng.nextInt(120)}, ${_streets[_rng.nextInt(_streets.length)]}',
      pickup: pickup,
      customerName: _customers[_rng.nextInt(_customers.length)],
      customerPhone: '+910000000000',
      customerAddress:
          'Flat ${100 + _rng.nextInt(800)}, ${_streets[_rng.nextInt(_streets.length)]}',
      dropoff: dropoff,
      items: items,
      payout: payout,
      cashToCollect: cod,
      tripKm: tripKm,
      createdAt: DateTime.now(),
    );
  }

  LatLng _offset(LatLng from, double meters) =>
      _distance.offset(from, meters, _rng.nextDouble() * 360);

  @override
  Future<void> accept(String orderId) => _log('accept $orderId');

  @override
  Future<void> decline(String orderId) => _log('decline $orderId');

  @override
  Future<void> updateStage(String orderId, OrderStage stage) =>
      _log('stage $orderId → ${stage.name}');

  Future<void> _log(String msg) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    debugPrint('[MockOrderApi] $msg');
  }
}

/// Talks to the dispatch API and keeps completed deliveries on the device.
class OrderRepository {
  OrderRepository(this._api, this._prefs);

  final OrderApi _api;
  final SharedPreferences _prefs;
  static const _historyKey = 'delivery_history';
  static const _maxHistory = 200;
  static const _activeKey = 'active_order';
  static const _shiftKey = 'shift_started_at';

  Future<DeliveryOrder> nextOffer(LatLng near) => _api.nextOffer(near);
  Future<void> accept(String id) => _api.accept(id);
  Future<void> decline(String id) => _api.decline(id);
  Future<void> updateStage(String id, OrderStage stage) =>
      _api.updateStage(id, stage);

  /// The delivery in progress, so it survives the app being closed.
  DeliveryOrder? loadActive() {
    final raw = _prefs.getString(_activeKey);
    if (raw == null) return null;
    try {
      return DeliveryOrder.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null; // corrupt or from an older app version
    }
  }

  Future<void> saveActive(DeliveryOrder? order) => order == null
      ? _prefs.remove(_activeKey)
      : _prefs.setString(_activeKey, jsonEncode(order.toJson()));

  DateTime? loadShiftStart() {
    final raw = _prefs.getString(_shiftKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<void> saveShiftStart(DateTime? t) => t == null
      ? _prefs.remove(_shiftKey)
      : _prefs.setString(_shiftKey, t.toIso8601String());

  List<DeliveryOrder> loadHistory() {
    final raw = _prefs.getStringList(_historyKey) ?? const [];
    return [
      for (final s in raw)
        DeliveryOrder.fromJson(jsonDecode(s) as Map<String, dynamic>),
    ];
  }

  Future<void> saveHistory(List<DeliveryOrder> history) => _prefs.setStringList(
    _historyKey,
    [for (final o in history.take(_maxHistory)) jsonEncode(o.toJson())],
  );
}
