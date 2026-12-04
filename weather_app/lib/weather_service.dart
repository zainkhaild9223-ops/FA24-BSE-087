import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

/// Open-Meteo: free for non-commercial use, no API key.
/// Forecast API + Air Quality API + Geocoding API.
class WeatherService {
  Future<Map<String, dynamic>> _get(Uri uri) async {
    final res = await http.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw Exception('Server error ${res.statusCode}');
    }
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }

  Future<List<City>> search(String query) async {
    final json = await _get(Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': query,
      'count': '10',
      'language': 'en',
    }));
    return ((json['results'] as List?) ?? [])
        .map((e) => City.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Raw forecast JSON, so the app can save it for offline use.
  Future<Map<String, dynamic>> forecastJson(City city) async {
    return _get(Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '${city.lat}',
      'longitude': '${city.lon}',
      'current':
          'temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,surface_pressure,weather_code,is_day,uv_index',
      'hourly': 'temperature_2m,weather_code,precipitation_probability,is_day,uv_index',
      'daily':
          'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset',
      'timezone': 'auto',
      'temperature_unit': 'celsius',
      'wind_speed_unit': 'kmh',
      'forecast_days': '7',
    }));
  }

  Future<Weather> forecast(City city) async {
    return Weather.fromJson(await forecastJson(city));
  }

  /// Raw air quality JSON, so the app can save it for offline use.
  Future<Map<String, dynamic>> airQualityJson(City city) async {
    return _get(Uri.https('air-quality-api.open-meteo.com', '/v1/air-quality', {
      'latitude': '${city.lat}',
      'longitude': '${city.lon}',
      'current': 'us_aqi,pm2_5,pm10,ozone,nitrogen_dioxide',
    }));
  }

  Future<AirQuality> airQuality(City city) async {
    final json = await airQualityJson(city);
    return AirQuality.fromJson(json['current'] as Map<String, dynamic>);
  }
}
