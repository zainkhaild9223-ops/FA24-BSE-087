import 'dart:async';
import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

/// GPS location. The position comes from the phone/browser GPS
/// (geolocator). The city name comes from the free BigDataCloud
/// reverse-geocode API (no key). Works on Android, iOS and web,
/// so there is no platform geocoding plugin to break the build.
class LocationService {
  Future<City> currentCity() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw Exception('Location is turned off. Turn on GPS and try again.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw Exception('Location permission denied.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location is blocked. Allow it from app settings.');
    }

    // GPS gets 15 seconds. Without a limit the button can spin forever.
    late final Position pos;
    try {
      pos = await Geolocator.getCurrentPosition(
          timeLimit: const Duration(seconds: 15));
    } on TimeoutException {
      throw Exception('GPS timed out. Try again outside or near a window.');
    }
    var name = 'Current location';
    var region = '';
    try {
      final res = await http
          .get(Uri.https('api.bigdatacloud.net', '/data/reverse-geocode-client', {
            'latitude': '${pos.latitude}',
            'longitude': '${pos.longitude}',
            'localityLanguage': 'en',
          }))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final j =
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        name = (j['city'] as String?) ??
            (j['locality'] as String?) ??
            (j['principalSubdivision'] as String?) ??
            name;
        region = [
          j['principalSubdivision'] as String?,
          j['countryName'] as String?,
        ].whereType<String>().join(', ');
      }
    } catch (_) {
      // City name failed: still use the GPS coordinates.
    }
    return City(name, region, pos.latitude, pos.longitude);
  }
}
