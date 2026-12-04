import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Everything the app saves on the phone is now in SQLite:
/// last city, unit, favourite cities, and the last good weather
/// data so the app still works offline.
///
/// Two tables in skycast.db:
///   favourites (id, name, region, lat, lon)
///   settings   (key, value) - city, fahrenheit, cached forecast/air
class Storage {
  static const _dbName = 'skycast.db';
  static const _cityKey = 'city';
  static const _fahrenheitKey = 'fahrenheit';
  static const _forecastKey = 'cached_forecast';
  static const _airKey = 'cached_air';
  static const _updatedKey = 'cached_updated';

  static Database? _db;

  static Future<Database> _database() async {
    if (_db != null) return _db!;
    final path = join(await getDatabasesPath(), _dbName);
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE favourites('
          'id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'name TEXT, region TEXT, lat REAL, lon REAL)',
        );
        await db.execute(
          'CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT)',
        );
      },
    );
    return _db!;
  }

  static Future<void> _saveSetting(String key, String value) async {
    final db = await _database();
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<String?> _loadSetting(String key) async {
    final db = await _database();
    final rows = await db.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  static Future<void> saveCity(City city) async {
    await _saveSetting(_cityKey, jsonEncode(city.toJson()));
  }

  static Future<City?> loadCity() async {
    final s = await _loadSetting(_cityKey);
    if (s == null) return null;
    try {
      return City.fromJson(jsonDecode(s) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveFahrenheit(bool value) async {
    await _saveSetting(_fahrenheitKey, value ? '1' : '0');
  }

  static Future<bool> loadFahrenheit() async {
    final s = await _loadSetting(_fahrenheitKey);
    return s == '1';
  }

  static Future<List<City>> loadFavourites() async {
    final db = await _database();
    final rows = await db.query('favourites', orderBy: 'id');
    final out = <City>[];
    for (final row in rows) {
      out.add(City(
        row['name'] as String,
        row['region'] as String,
        (row['lat'] as num).toDouble(),
        (row['lon'] as num).toDouble(),
      ));
    }
    return out;
  }

  static Future<void> saveFavourites(List<City> cities) async {
    final db = await _database();
    await db.delete('favourites');
    for (final c in cities) {
      await db.insert('favourites', {
        'name': c.name,
        'region': c.region,
        'lat': c.lat,
        'lon': c.lon,
      });
    }
  }

  static Future<void> saveCache(String forecastJson, String airJson) async {
    await _saveSetting(_forecastKey, forecastJson);
    await _saveSetting(_airKey, airJson);
    await _saveSetting(
        _updatedKey, DateTime.now().millisecondsSinceEpoch.toString());
  }

  static Future<CachedData> loadCache() async {
    final forecast = await _loadSetting(_forecastKey);
    final air = await _loadSetting(_airKey);
    final ms = await _loadSetting(_updatedKey);
    final millis = ms == null ? null : int.tryParse(ms);
    return CachedData(
      forecast,
      air,
      millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis),
    );
  }
}

class CachedData {
  final String? forecastJson;
  final String? airJson;
  final DateTime? updated;

  const CachedData(this.forecastJson, this.airJson, this.updated);
}
