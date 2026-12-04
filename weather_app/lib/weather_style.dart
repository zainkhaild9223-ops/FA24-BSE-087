import 'package:flutter/material.dart';

/// Turns a WMO weather code into a label, icon and background.
class WeatherStyle {
  final String label;
  final IconData icon;
  final Color iconColor;
  final List<Color> background;

  const WeatherStyle(this.label, this.icon, this.iconColor, this.background);

  factory WeatherStyle.of(int code, bool isDay) {
    const sun = Color(0xFFFFD54F);
    const moon = Color(0xFFE1E8FF);
    const cloud = Color(0xFFECEFF4);
    const rain = Color(0xFF90CAF9);

    // Backgrounds stay dark enough for white text.
    final clear = isDay
        ? const [Color(0xFF1565C0), Color(0xFF2B7BC4)]
        : const [Color(0xFF0B1026), Color(0xFF2A3466)];
    final grey = isDay
        ? const [Color(0xFF455A74), Color(0xFF6B7F99)]
        : const [Color(0xFF151B28), Color(0xFF343F55)];
    const wet = [Color(0xFF1F3347), Color(0xFF456580)];
    const snow = [Color(0xFF3E5C7E), Color(0xFF6E8CAB)];
    const storm = [Color(0xFF17132B), Color(0xFF473B6B)];

    if (code <= 1) {
      return WeatherStyle(
        code == 0 ? 'Clear sky' : 'Mainly clear',
        isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round,
        isDay ? sun : moon,
        clear,
      );
    }
    if (code == 2) {
      return WeatherStyle('Partly cloudy',
          isDay ? Icons.wb_cloudy_rounded : Icons.nights_stay_rounded, cloud, clear);
    }
    if (code == 3) {
      return WeatherStyle('Overcast', Icons.cloud_rounded, cloud, grey);
    }
    if (code == 45 || code == 48) {
      return WeatherStyle('Fog', Icons.foggy, cloud, grey);
    }
    if (code >= 51 && code <= 57) {
      return const WeatherStyle('Drizzle', Icons.grain_rounded, rain, wet);
    }
    if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) {
      return const WeatherStyle('Rain', Icons.water_drop_rounded, rain, wet);
    }
    if ((code >= 71 && code <= 77) || code == 85 || code == 86) {
      return const WeatherStyle('Snow', Icons.ac_unit_rounded, Colors.white, snow);
    }
    if (code >= 95) {
      return const WeatherStyle('Thunderstorm', Icons.thunderstorm_rounded, sun, storm);
    }
    return WeatherStyle('Cloudy', Icons.cloud_rounded, cloud, grey);
  }
}
