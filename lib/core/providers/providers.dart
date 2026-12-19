import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/repositories/location_repository.dart';
import '../../data/repositories/order_repository.dart';
import '../../data/services/launcher_service.dart';
import '../../data/services/location_service.dart';
import '../../data/services/routing_service.dart';

/// Overridden in main() with the loaded instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

final locationServiceProvider = Provider<LocationService>(
  (ref) => LocationService(),
);

final locationApiProvider = Provider<LocationApi>((ref) => MockLocationApi());

final locationRepositoryProvider = Provider<LocationRepository>(
  (ref) => LocationRepository(ref.watch(locationApiProvider)),
);

final orderApiProvider = Provider<OrderApi>((ref) => MockOrderApi());

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => OrderRepository(
    ref.watch(orderApiProvider),
    ref.watch(sharedPreferencesProvider),
  ),
);

final launcherServiceProvider = Provider<LauncherService>(
  (ref) => LauncherService(),
);

final routingServiceProvider = Provider<RoutingService>(
  (ref) => OsrmRoutingService(),
);
