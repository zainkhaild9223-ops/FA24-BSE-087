import 'package:flutter/material.dart';

import 'models.dart';
import 'weather_style.dart';

String degrees(double celsius, bool fahrenheit) =>
    '${(fahrenheit ? celsius * 9 / 5 + 32 : celsius).round()}°';

String clock(DateTime? t) {
  if (t == null) return '--';
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${t.hour < 12 ? 'AM' : 'PM'}';
}

String hourLabel(DateTime t) =>
    '${t.hour % 12 == 0 ? 12 : t.hour % 12} ${t.hour < 12 ? 'AM' : 'PM'}';

String uvLabel(double uv) {
  if (uv < 3) return 'Low';
  if (uv < 6) return 'Moderate';
  if (uv < 8) return 'High';
  if (uv < 11) return 'Very high';
  return 'Extreme';
}

/// Wind direction in degrees (0 = north) as a compass point, e.g. 'NW'.
/// Empty string when the direction is unknown.
String compass(double? degrees) {
  if (degrees == null) return '';
  const dirs = [
    'N', 'NNE', 'NE', 'ENE', 'E', 'ESE', 'SE', 'SSE',
    'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW',
  ];
  return dirs[((degrees + 11.25) / 22.5).floor() % 16];
}

Color aqiColor(int aqi) {
  if (aqi <= 50) return const Color(0xFF4CAF50);
  if (aqi <= 100) return const Color(0xFFFFC107);
  if (aqi <= 150) return const Color(0xFFFF9800);
  if (aqi <= 200) return const Color(0xFFF44336);
  if (aqi <= 300) return const Color(0xFF9C27B0);
  return const Color(0xFF7B1FA2);
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _white = TextStyle(color: Colors.white);
const _faded = TextStyle(color: Colors.white70, fontSize: 13);

class GlassCard extends StatelessWidget {
  final String? title;
  final Widget child;

  const GlassCard({super.key, this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Text(title!,
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5)),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}

class CurrentCard extends StatelessWidget {
  final Weather weather;
  final WeatherStyle style;
  final bool fahrenheit;

  const CurrentCard(
      {super.key,
      required this.weather,
      required this.style,
      required this.fahrenheit});

  @override
  Widget build(BuildContext context) {
    final today = weather.days.isNotEmpty ? weather.days.first : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Icon(style.icon, size: 96, color: style.iconColor),
          Text(degrees(weather.temp, fahrenheit),
              style: const TextStyle(
                  fontSize: 96,
                  fontWeight: FontWeight.w200,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                        color: Colors.black26,
                        blurRadius: 24,
                        offset: Offset(0, 4)),
                  ])),
          Text(style.label,
              style: const TextStyle(fontSize: 22, color: Colors.white)),
          const SizedBox(height: 4),
          Text(
              today == null
                  ? 'Feels like ${degrees(weather.feelsLike, fahrenheit)}'
                  : 'H ${degrees(today.max, fahrenheit)}   L ${degrees(today.min, fahrenheit)}   Feels like ${degrees(weather.feelsLike, fahrenheit)}',
              textAlign: TextAlign.center,
              style: _faded),
        ],
      ),
    );
  }
}

class HourlyCard extends StatelessWidget {
  final List<HourForecast> hours;
  final bool fahrenheit;

  const HourlyCard({super.key, required this.hours, required this.fahrenheit});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      title: 'NEXT 24 HOURS',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < hours.length; i++) _hour(i, hours[i]),
          ],
        ),
      ),
    );
  }

  Widget _hour(int i, HourForecast h) {
    final style = WeatherStyle.of(h.code, h.isDay);
    return SizedBox(
      width: 68,
      child: Column(
        children: [
          Text(i == 0 ? 'Now' : hourLabel(h.time), style: _faded),
          const SizedBox(height: 8),
          Icon(style.icon,
              color: style.iconColor, semanticLabel: style.label),
          const SizedBox(height: 8),
          Text(degrees(h.temp, fahrenheit), style: _white),
          Text('${h.rainChance}%', style: _faded),
        ],
      ),
    );
  }
}

class DailyCard extends StatelessWidget {
  final List<DayForecast> days;
  final bool fahrenheit;

  const DailyCard({super.key, required this.days, required this.fahrenheit});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      title: '7-DAY FORECAST',
      child: Column(
        children: [
          for (var i = 0; i < days.length; i++) ...[
            _day(i, days[i]),
            if (i < days.length - 1)
              const Divider(height: 1, color: Colors.white10),
          ],
        ],
      ),
    );
  }

  Widget _day(int i, DayForecast d) {
    final style = WeatherStyle.of(d.code, true);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
              child: Text(i == 0 ? 'Today' : _weekdays[d.date.weekday - 1],
                  style: _white)),
          Icon(style.icon,
              color: style.iconColor, semanticLabel: style.label),
          Expanded(
              child: Text('Rain ${d.rainChance}%',
                  textAlign: TextAlign.center, style: _faded)),
          Text(degrees(d.min, fahrenheit), style: _faded),
          const SizedBox(width: 16),
          Text(degrees(d.max, fahrenheit), style: _white),
        ],
      ),
    );
  }
}

/// Air quality card: big AQI number, category, colour bar and pollutants.
class AirQualityCard extends StatelessWidget {
  final AirQuality air;

  const AirQualityCard({super.key, required this.air});

  @override
  Widget build(BuildContext context) {
    // Bar is full at AQI 300 (above that it stays full).
    final fraction = air.aqi >= 300 ? 1.0 : air.aqi / 300;
    return GlassCard(
      title: 'AIR QUALITY',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('${air.aqi}',
                  style: const TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('US AQI',
                        style: _faded.copyWith(fontWeight: FontWeight.w600)),
                    Text(air.category,
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.15),
              valueColor:
                  AlwaysStoppedAnimation<Color>(aqiColor(air.aqi)),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip('PM2.5  ${air.pm25.toStringAsFixed(1)} µg/m³'),
              _chip('PM10  ${air.pm10.toStringAsFixed(1)} µg/m³'),
              _chip('Ozone  ${air.ozone.toStringAsFixed(0)} µg/m³'),
              _chip('NO₂  ${air.no2.toStringAsFixed(0)} µg/m³'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text, style: const TextStyle(color: Colors.white)),
    );
  }
}

class DetailsGrid extends StatelessWidget {
  final Weather weather;
  final bool fahrenheit;

  const DetailsGrid(
      {super.key, required this.weather, required this.fahrenheit});

  @override
  Widget build(BuildContext context) {
    final today = weather.days.isNotEmpty ? weather.days.first : null;
    final windSpeed = fahrenheit
        ? (weather.wind * 0.621371).round()
        : weather.wind.round();
    final windUnit = fahrenheit ? 'mph' : 'km/h';
    final dir = compass(weather.windDir);
    final wind = dir.isEmpty ? '$windSpeed $windUnit' : '$windSpeed $windUnit $dir';

    return Column(
      children: [
        _pair(
          _tile(Icons.water_drop_outlined, 'Humidity', '${weather.humidity}%'),
          _tile(Icons.air_rounded, 'Wind', wind),
        ),
        const SizedBox(height: 12),
        _pair(
          _tile(Icons.wb_twilight_rounded, 'Sunrise',
              today == null ? '--' : clock(today.sunrise)),
          _tile(Icons.nights_stay_outlined, 'Sunset',
              today == null ? '--' : clock(today.sunset)),
        ),
        const SizedBox(height: 12),
        _pair(
          _tile(Icons.speed_rounded, 'Pressure',
              '${weather.pressure.round()} hPa'),
          _tile(Icons.umbrella_outlined, 'Rain chance',
              today == null ? '--' : '${today.rainChance}%'),
        ),
        const SizedBox(height: 12),
        _pair(
          _tile(Icons.wb_sunny_rounded, 'UV index',
              '${weather.uvIndex.toStringAsFixed(1)}  ${uvLabel(weather.uvIndex)}'),
          _tile(Icons.wb_sunny_outlined, 'UV max today',
              weather.uvMaxToday.toStringAsFixed(1)),
        ),
      ],
    );
  }

  Widget _pair(Widget a, Widget b) => Row(
        children: [
          Expanded(child: a),
          const SizedBox(width: 12),
          Expanded(child: b),
        ],
      );

  Widget _tile(IconData icon, String label, String value) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white70),
          const SizedBox(height: 8),
          Text(label, style: _faded),
          Text(value,
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.white)),
        ],
      ),
    );
  }
}
