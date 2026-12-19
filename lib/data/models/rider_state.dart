import 'delivery_order.dart';

/// Immutable UI state for the delivery-rider flow.
class RiderState {
  const RiderState({
    this.isOnline = false,
    this.isGoingOnline = false,
    this.shiftStartedAt,
    this.offer,
    this.offerExpiresAt,
    this.active,
    this.distanceToTarget,
    this.speed = 0,
    this.history = const [],
    this.message,
  });

  final bool isOnline;
  final bool isGoingOnline;
  final DateTime? shiftStartedAt;

  /// An order waiting for accept/decline.
  final DeliveryOrder? offer;
  final DateTime? offerExpiresAt;

  /// The order being delivered.
  final DeliveryOrder? active;

  /// Meters from the rider to the active order's next stop.
  final double? distanceToTarget;

  /// Latest speed in m/s.
  final double speed;
  final List<DeliveryOrder> history;
  final String? message;

  /// Assumed average city speed when the rider is stopped (≈20 km/h).
  static const double _fallbackSpeed = 5.5;

  int? get etaMinutes {
    final d = distanceToTarget;
    if (d == null) return null;
    final v = speed > 2 ? speed : _fallbackSpeed;
    return (d / v / 60).ceil();
  }

  List<DeliveryOrder> get today {
    final now = DateTime.now();
    return history.where((o) {
      final t = o.deliveredAt;
      return t != null &&
          t.year == now.year &&
          t.month == now.month &&
          t.day == now.day;
    }).toList();
  }

  double get todayEarnings => today.fold(0, (sum, o) => sum + o.payout);
  double get todayCash => today.fold(0, (sum, o) => sum + o.cashToCollect);
  double get totalEarnings => history.fold(0, (sum, o) => sum + o.payout);

  RiderState copyWith({
    bool? isOnline,
    bool? isGoingOnline,
    DateTime? Function()? shiftStartedAt,
    DeliveryOrder? Function()? offer,
    DateTime? Function()? offerExpiresAt,
    DeliveryOrder? Function()? active,
    double? Function()? distanceToTarget,
    double? speed,
    List<DeliveryOrder>? history,
    String? Function()? message,
  }) => RiderState(
    isOnline: isOnline ?? this.isOnline,
    isGoingOnline: isGoingOnline ?? this.isGoingOnline,
    shiftStartedAt: shiftStartedAt != null
        ? shiftStartedAt()
        : this.shiftStartedAt,
    offer: offer != null ? offer() : this.offer,
    offerExpiresAt: offerExpiresAt != null
        ? offerExpiresAt()
        : this.offerExpiresAt,
    active: active != null ? active() : this.active,
    distanceToTarget: distanceToTarget != null
        ? distanceToTarget()
        : this.distanceToTarget,
    speed: speed ?? this.speed,
    history: history ?? this.history,
    message: message != null ? message() : this.message,
  );
}
