import 'package:background_location_tracker/core/providers/providers.dart';
import 'package:background_location_tracker/core/utils/geo.dart';
import 'package:background_location_tracker/data/models/nav_route.dart';
import 'package:background_location_tracker/data/services/routing_service.dart';
import 'package:background_location_tracker/viewmodels/navigation_viewmodel.dart';
import 'package:background_location_tracker/viewmodels/rider_viewmodel.dart';
import 'package:background_location_tracker/viewmodels/tracking_viewmodel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'rider_viewmodel_test.dart'
    show
        FakeLocationService,
        FakeOrderApi,
        RecordingLocationApi,
        at,
        settle,
        start,
        pickup;

/// An L-shaped route: north from start, then east, with one right turn.
const corner = LatLng(12.9760, 77.5946);
final lRoute = [start, corner, const LatLng(12.9760, 77.6000)];

class FakeRouting implements RoutingService {
  int calls = 0;
  bool fail = false;

  @override
  Future<NavRoute> route(LatLng from, LatLng to) async {
    calls++;
    if (fail) throw Exception('offline');
    return NavRoute.build(
      points: [from, ...lRoute.skip(1)],
      steps: [
        NavStep(type: 'depart', modifier: '', name: 'A Road', location: from),
        const NavStep(
          type: 'turn',
          modifier: 'right',
          name: 'B Road',
          location: corner,
        ),
        NavStep(type: 'arrive', modifier: '', name: '', location: lRoute.last),
      ],
      distance: 1080,
      duration: 180,
    );
  }
}

void main() {
  group('geo', () {
    test('projects a point onto the route and measures progress', () {
      final cum = cumulativeDistances(lRoute);
      // 20 m east of the first leg, halfway up it.
      final p = projectOnRoute(lRoute, cum, const LatLng(12.9738, 77.59478))!;
      expect(p.segment, 0);
      expect(p.offRoute, closeTo(20, 3));
      expect(p.along, closeTo(cum[1] / 2, 10));
    });

    test('step instructions read naturally', () {
      const turn = NavStep(
        type: 'turn',
        modifier: 'left',
        name: 'MG Road',
        location: start,
      );
      const round = NavStep(
        type: 'roundabout',
        modifier: 'right',
        name: '',
        location: start,
        exit: 2,
      );
      expect(turn.instruction, 'Turn left onto MG Road');
      expect(round.instruction, 'At the roundabout, take exit 2');
    });
  });

  group('NavigationViewModel', () {
    late ProviderContainer c;
    late FakeLocationService location;
    late FakeRouting routing;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      location = FakeLocationService();
      routing = FakeRouting();
      c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          locationServiceProvider.overrideWithValue(location),
          locationApiProvider.overrideWithValue(RecordingLocationApi()),
          orderApiProvider.overrideWithValue(FakeOrderApi()),
          routingServiceProvider.overrideWithValue(routing),
        ],
      );
      c.listen(riderViewModelProvider, (_, _) {});
      c.listen(trackingViewModelProvider, (_, _) {});

      final rider = c.read(riderViewModelProvider.notifier);
      await rider.goOnline();
      location.controller.add(at(start));
      await settle();
      await rider.acceptOffer();
    });

    tearDown(() => c.dispose());

    test('routes to the stop and announces the next turn', () async {
      c.listen(navigationViewModelProvider, (_, _) {});
      await settle();
      final s = c.read(navigationViewModelProvider);
      expect(s.target, pickup);
      expect(routing.calls, 1);
      expect(s.nextStep?.instruction, 'Turn right onto B Road');
      expect(s.distanceToNextStep, closeTo(487, 15));
      expect(s.remainingSeconds, closeTo(180, 20));

      // Drive past the corner: next step becomes the arrival.
      location.controller.add(at(const LatLng(12.9760, 77.5970)));
      await settle();
      expect(c.read(navigationViewModelProvider).nextStep?.type, 'arrive');
      expect(routing.calls, 1); // still on route: no reroute
    });

    test('detects leaving the route; reroute waits for the cooldown', () async {
      c.listen(navigationViewModelProvider, (_, _) {});
      await settle();
      location.controller.add(at(const LatLng(12.9716, 77.5990))); // ~470 m off
      await settle();
      // Cooldown blocks an immediate reroute right after the first fetch…
      expect(routing.calls, 1);
      expect(
        c.read(navigationViewModelProvider).progress!.offRoute,
        greaterThan(50),
      );
    });

    test('falls back to a direct line when routing fails', () async {
      routing.fail = true;
      c.listen(navigationViewModelProvider, (_, _) {});
      await settle();
      final s = c.read(navigationViewModelProvider);
      expect(s.route?.isDirect, isTrue);
      expect(s.notice, contains('direct line'));
    });
  });
}
