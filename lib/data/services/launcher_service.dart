import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

/// Hands off to other apps: turn-by-turn navigation and phone calls.
class LauncherService {
  /// Opens Google Maps directions (app if installed, else the browser).
  Future<bool> navigateTo(LatLng to) => launchUrl(
    Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${to.latitude},${to.longitude}',
      'travelmode': 'driving',
    }),
    mode: LaunchMode.externalApplication,
  );

  Future<bool> call(String phone) => launchUrl(Uri(scheme: 'tel', path: phone));
}
