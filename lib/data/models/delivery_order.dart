import 'package:latlong2/latlong.dart';

/// Where the rider is in one delivery.
enum OrderStage {
  toPickup('Heading to restaurant', 'Arrived at restaurant'),
  atPickup('At restaurant', 'Picked up order'),
  toDropoff('Heading to customer', 'Arrived at customer'),
  atDropoff('At customer', 'Mark as delivered'),
  delivered('Delivered', '');

  const OrderStage(this.title, this.actionLabel);

  /// Shown as the current status.
  final String title;

  /// Label of the button that moves to the next stage.
  final String actionLabel;

  bool get headingToPickup => index <= atPickup.index;
  OrderStage? get next =>
      this == delivered ? null : OrderStage.values[index + 1];
}

class DeliveryOrder {
  const DeliveryOrder({
    required this.id,
    required this.restaurantName,
    required this.restaurantAddress,
    required this.pickup,
    required this.customerName,
    required this.customerPhone,
    required this.customerAddress,
    required this.dropoff,
    required this.items,
    required this.payout,
    required this.tripKm,
    required this.createdAt,
    this.cashToCollect = 0,
    this.stage = OrderStage.toPickup,
    this.acceptedAt,
    this.pickedUpAt,
    this.deliveredAt,
  });

  final String id;
  final String restaurantName;
  final String restaurantAddress;
  final LatLng pickup;
  final String customerName;
  final String customerPhone;
  final String customerAddress;
  final LatLng dropoff;
  final List<String> items;

  /// Rider's earning for this order.
  final double payout;

  /// Cash on delivery to collect (0 = prepaid).
  final double cashToCollect;

  /// Restaurant → customer distance.
  final double tripKm;
  final DateTime createdAt;
  final OrderStage stage;
  final DateTime? acceptedAt;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;

  /// The stop the rider is currently heading to.
  LatLng get target => stage.headingToPickup ? pickup : dropoff;

  Duration? get deliveryTime => acceptedAt == null || deliveredAt == null
      ? null
      : deliveredAt!.difference(acceptedAt!);

  DeliveryOrder copyWith({
    OrderStage? stage,
    DateTime? acceptedAt,
    DateTime? pickedUpAt,
    DateTime? deliveredAt,
  }) => DeliveryOrder(
    id: id,
    restaurantName: restaurantName,
    restaurantAddress: restaurantAddress,
    pickup: pickup,
    customerName: customerName,
    customerPhone: customerPhone,
    customerAddress: customerAddress,
    dropoff: dropoff,
    items: items,
    payout: payout,
    cashToCollect: cashToCollect,
    tripKm: tripKm,
    createdAt: createdAt,
    stage: stage ?? this.stage,
    acceptedAt: acceptedAt ?? this.acceptedAt,
    pickedUpAt: pickedUpAt ?? this.pickedUpAt,
    deliveredAt: deliveredAt ?? this.deliveredAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'restaurantName': restaurantName,
    'restaurantAddress': restaurantAddress,
    'pickup': [pickup.latitude, pickup.longitude],
    'customerName': customerName,
    'customerPhone': customerPhone,
    'customerAddress': customerAddress,
    'dropoff': [dropoff.latitude, dropoff.longitude],
    'items': items,
    'payout': payout,
    'cashToCollect': cashToCollect,
    'tripKm': tripKm,
    'createdAt': createdAt.toIso8601String(),
    'stage': stage.name,
    'acceptedAt': acceptedAt?.toIso8601String(),
    'pickedUpAt': pickedUpAt?.toIso8601String(),
    'deliveredAt': deliveredAt?.toIso8601String(),
  };

  factory DeliveryOrder.fromJson(Map<String, dynamic> j) {
    LatLng ll(List<dynamic> v) =>
        LatLng((v[0] as num).toDouble(), (v[1] as num).toDouble());
    DateTime? dt(Object? v) => v == null ? null : DateTime.parse(v as String);
    return DeliveryOrder(
      id: j['id'] as String,
      restaurantName: j['restaurantName'] as String,
      restaurantAddress: j['restaurantAddress'] as String,
      pickup: ll(j['pickup'] as List),
      customerName: j['customerName'] as String,
      customerPhone: j['customerPhone'] as String,
      customerAddress: j['customerAddress'] as String,
      dropoff: ll(j['dropoff'] as List),
      items: (j['items'] as List).cast<String>(),
      payout: (j['payout'] as num).toDouble(),
      cashToCollect: (j['cashToCollect'] as num? ?? 0).toDouble(),
      tripKm: (j['tripKm'] as num).toDouble(),
      createdAt: DateTime.parse(j['createdAt'] as String),
      stage: OrderStage.values.byName(j['stage'] as String),
      acceptedAt: dt(j['acceptedAt']),
      pickedUpAt: dt(j['pickedUpAt']),
      deliveredAt: dt(j['deliveredAt']),
    );
  }
}
