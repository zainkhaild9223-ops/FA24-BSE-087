class City {
  final String name;
  final String region;
  final double lat;
  final double lon;

  const City(this.name, this.region, this.lat, this.lon);

  factory City.fromJson(Map<String, dynamic> j) => City(
        j['name'] as String,
        (j['region'] ??
            [j['admin1'], j['country']].whereType<String>().join(', ')) as String,
        ((j['latitude'] ?? j['lat']) as num).toDouble(),
        ((j['longitude'] ?? j['lon']) as num).toDouble(),
      );

  Map<String, dynamic> toJson() =>
      {'name': name, 'region': region, 'lat': lat, 'lon': lon};
}

class HourForecast {
  final DateTime time;
  final double temp;
  final int code;
  final int rainChance;
  final bool isDay;

  const HourForecast(
      this.time, this.temp, this.code, this.rainChance, this.isDay);
}

class DayForecast {
  final DateTime date;
  final int code;
  final double min;
  final double max;
  final int rainChance;
  final DateTime? sunrise;
  final DateTime? sunset;

  const DayForecast(this.date, this.code, this.min, this.max, this.rainChance,
      this.sunrise, this.sunset);
}

class Weather {
  final double temp;
  final double feelsLike;
  final int humidity;
  final double wind;
  final double pressure;
  final int code;
  final bool isDay;
  final double uvIndex;
  final double uvMaxToday;
  final double? windDir;
  final List<HourForecast> hours;
  final List<DayForecast> days;

  const Weather({
    required this.temp,
    required this.feelsLike,
    required this.humidity,
    required this.wind,
    required this.pressure,
    required this.code,
    required this.isDay,
    required this.uvIndex,
    required this.uvMaxToday,
    required this.hours,
    required this.days,
    this.windDir,
  });

  factory Weather.fromJson(Map<String, dynamic> j) {
    final c = j['current'] as Map<String, dynamic>;
    final h = j['hourly'] as Map<String, dynamic>;
    final d = j['daily'] as Map<String, dynamic>;

    double dbl(dynamic v) => (v as num?)?.toDouble() ?? 0;
    int integer(dynamic v) => (v as num?)?.round() ?? 0;
    DateTime? date(dynamic v) => v == null ? null : DateTime.tryParse(v as String);

    // Times are in the city's local time. Start the hourly list at its current hour.
    final now = DateTime.parse(c['time'] as String);
    final thisHour = DateTime(now.year, now.month, now.day, now.hour);

    final hours = <HourForecast>[];
    final times = h['time'] as List;
    final uvHours = (h['uv_index'] as List?) ?? [];
    var uvMaxToday = 0.0;
    for (var i = 0; i < times.length && hours.length < 24; i++) {
      final t = DateTime.parse(times[i] as String);
      if (t.isBefore(thisHour)) continue;
      hours.add(HourForecast(
        t,
        dbl(h['temperature_2m'][i]),
        integer(h['weather_code'][i]),
        integer(h['precipitation_probability'][i]),
        h['is_day'][i] == 1,
      ));
      // Today's highest UV is the max of today's hourly values.
      if (i < uvHours.length &&
          t.year == now.year &&
          t.month == now.month &&
          t.day == now.day) {
        final uv = dbl(uvHours[i]);
        if (uv > uvMaxToday) uvMaxToday = uv;
      }
    }

    final days = <DayForecast>[
      for (var i = 0; i < (d['time'] as List).length; i++)
        DayForecast(
          DateTime.parse(d['time'][i] as String),
          integer(d['weather_code'][i]),
          dbl(d['temperature_2m_min'][i]),
          dbl(d['temperature_2m_max'][i]),
          integer(d['precipitation_probability_max'][i]),
          date(d['sunrise'][i]),
          date(d['sunset'][i]),
        ),
    ];

    return Weather(
      temp: dbl(c['temperature_2m']),
      feelsLike: dbl(c['apparent_temperature']),
      humidity: integer(c['relative_humidity_2m']),
      wind: dbl(c['wind_speed_10m']),
      pressure: dbl(c['surface_pressure']),
      code: integer(c['weather_code']),
      isDay: c['is_day'] == 1,
      uvIndex: dbl(c['uv_index']),
      uvMaxToday: uvMaxToday,
      windDir: c['wind_direction_10m'] == null
          ? null
          : (c['wind_direction_10m'] as num).toDouble(),
      hours: hours,
      days: days,
    );
  }
}

/// Air quality from the Open-Meteo Air Quality API (US AQI scale).
class AirQuality {
  final int aqi;
  final double pm25;
  final double pm10;
  final double ozone;
  final double no2;

  const AirQuality({
    required this.aqi,
    required this.pm25,
    required this.pm10,
    required this.ozone,
    required this.no2,
  });

  factory AirQuality.fromJson(Map<String, dynamic> j) {
    double dbl(dynamic v) => (v as num?)?.toDouble() ?? 0;
    return AirQuality(
      aqi: (j['us_aqi'] as num?)?.round() ?? 0,
      pm25: dbl(j['pm2_5']),
      pm10: dbl(j['pm10']),
      ozone: dbl(j['ozone']),
      no2: dbl(j['nitrogen_dioxide']),
    );
  }

  String get category {
    if (aqi <= 50) return 'Good';
    if (aqi <= 100) return 'Moderate';
    if (aqi <= 150) return 'Unhealthy for sensitive groups';
    if (aqi <= 200) return 'Unhealthy';
    if (aqi <= 300) return 'Very unhealthy';
    return 'Hazardous';
  }
}
