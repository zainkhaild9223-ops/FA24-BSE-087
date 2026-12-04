import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import 'location_service.dart';
import 'models.dart';
import 'search_screen.dart';
import 'storage.dart';
import 'weather_service.dart';
import 'weather_style.dart';
import 'widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service = WeatherService();
  final _location = LocationService();
  City _city = const City('Karachi', 'Sindh, Pakistan', 24.8607, 67.0011);
  Weather? _weather;
  AirQuality? _air;
  bool _loading = true;
  bool _locating = false;
  bool _fahrenheit = false;
  bool _offline = false;
  String? _error;
  DateTime? _updated;
  List<City> _favourites = [];
  Timer? _timer;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _restore();
    // Auto-refresh every 15 minutes.
    _timer = Timer.periodic(const Duration(minutes: 15), (_) {
      if (!_loading) _load(silent: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _restore() async {
    try {
      _fahrenheit = await Storage.loadFahrenheit();
      _city = await Storage.loadCity() ?? _city;
      _favourites = await Storage.loadFavourites();
    } catch (_) {
      // Bad or unavailable storage: keep the defaults.
    }
    await _load();
  }

  bool _sameCity(City a, City b) =>
      a.name == b.name &&
      (a.lat - b.lat).abs() < 0.01 &&
      (a.lon - b.lon).abs() < 0.01;

  bool get _isFavourite => _favourites.any((c) => _sameCity(c, _city));

  /// Runs one API call and returns null instead of throwing,
  /// so two calls can run together in Future.wait.
  static Future<Map<String, dynamic>?> _safeLoad(
      Future<Map<String, dynamic>> call) async {
    try {
      return await call;
    } catch (_) {
      return null;
    }
  }

  Future<void> _load({bool silent = false}) async {
    if (!mounted) return;
    final request = ++_request;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      // Forecast and air quality load together, so the app waits once
      // instead of twice. Forecast is required. Air quality is
      // optional: if it fails, the weather still shows without the
      // air card.
      final results = await Future.wait([
        _safeLoad(_service.forecastJson(_city)),
        _safeLoad(_service.airQualityJson(_city)),
      ]);
      final forecastJson = results[0];
      final airJson = results[1];
      if (forecastJson == null) throw Exception('forecast failed');
      final weather = Weather.fromJson(forecastJson);
      AirQuality? air;
      if (airJson != null) {
        try {
          air = AirQuality.fromJson(
              airJson['current'] as Map<String, dynamic>);
        } catch (_) {
          air = null;
        }
      }
      // Save a copy so the app still works offline next time.
      await Storage.saveCache(
          jsonEncode(forecastJson), airJson == null ? '' : jsonEncode(airJson));
      if (!mounted || request != _request) return;
      setState(() {
        _weather = weather;
        _air = air;
        _offline = false;
        _updated = DateTime.now();
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      // No internet: show the last saved data if there is any.
      final cached = await Storage.loadCache();
      if (cached.forecastJson != null) {
        try {
          final weather = Weather.fromJson(
              jsonDecode(cached.forecastJson!) as Map<String, dynamic>);
          AirQuality? air;
          if (cached.airJson != null && cached.airJson!.isNotEmpty) {
            try {
              final airJson =
                  jsonDecode(cached.airJson!) as Map<String, dynamic>;
              air = AirQuality.fromJson(
                  airJson['current'] as Map<String, dynamic>);
            } catch (_) {
              air = null;
            }
          }
          setState(() {
            _weather = weather;
            _air = air;
            _offline = true;
            _updated = cached.updated;
            _loading = false;
            _error = null;
          });
          if (!silent) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('No internet — showing saved data.')));
          }
          return;
        } catch (_) {
          // Saved data is broken: fall through to the error screen.
        }
      }
      setState(() {
        _error = 'Could not load weather. Check your internet and try again.';
        _loading = false;
      });
      if (_weather != null && !silent) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_error!)));
      }
    }
  }

  Future<void> _pickCity() async {
    final city = await Navigator.push<City>(
      context,
      MaterialPageRoute(
        builder: (_) => SearchScreen(favourites: _favourites),
      ),
    );
    if (!mounted) return;
    // Favourites may have changed on the search screen.
    try {
      _favourites = await Storage.loadFavourites();
    } catch (_) {
      // Keep the old list if storage fails.
    }
    if (city == null) {
      setState(() {});
      return;
    }
    setState(() {
      _city = city;
      _weather = null;
      _air = null;
    });
    await Storage.saveCity(city);
    await _load();
  }

  Future<void> _toggleFavourite() async {
    final list = List<City>.from(_favourites);
    if (_isFavourite) {
      list.removeWhere((c) => _sameCity(c, _city));
    } else {
      list.add(_city);
    }
    setState(() => _favourites = list);
    await Storage.saveFavourites(list);
  }

  Future<void> _useMyLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final city = await _location.currentCity();
      if (!mounted) return;
      setState(() {
        _city = city;
        _weather = null;
        _air = null;
        _locating = false;
      });
      await Storage.saveCity(city);
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() => _locating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _toggleUnit() async {
    setState(() => _fahrenheit = !_fahrenheit);
    await Storage.saveFahrenheit(_fahrenheit);
  }

  String _updatedText() {
    if (_updated == null) return 'Auto-refresh every 15 min';
    return 'Updated ${clock(_updated)}  •  Auto-refresh every 15 min';
  }

  @override
  Widget build(BuildContext context) {
    final w = _weather;
    final style = WeatherStyle.of(w?.code ?? 0, w?.isDay ?? true);

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 600),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: style.background,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  _header(),
                  Expanded(child: _body(w, style)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Round glass button for the header icons.
  Widget _circleButton(
      {required String tooltip,
      required VoidCallback? onPressed,
      required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(left: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: child,
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('SKYCAST',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 3,
                        color: Colors.white70)),
                Text(_city.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                Row(
                  children: [
                    const Icon(Icons.location_on_rounded,
                        size: 14, color: Colors.white70),
                    const SizedBox(width: 2),
                    Expanded(
                      child: Text(_city.region,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _circleButton(
            tooltip: 'My location',
            onPressed: _locating ? null : _useMyLocation,
            child: _locating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.my_location_rounded, color: Colors.white),
          ),
          _circleButton(
            tooltip:
                _isFavourite ? 'Remove from favourites' : 'Add to favourites',
            onPressed: _toggleFavourite,
            child: Icon(
              _isFavourite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: _isFavourite ? Colors.redAccent : Colors.white,
            ),
          ),
          _circleButton(
            tooltip: 'Switch °C / °F',
            onPressed: _toggleUnit,
            child: Text(_fahrenheit ? '°F' : '°C',
                style: const TextStyle(fontSize: 18, color: Colors.white)),
          ),
          _circleButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _load,
            child: const Icon(Icons.refresh_rounded, color: Colors.white),
          ),
          IconButton.filledTonal(
            tooltip: 'Search city',
            onPressed: _pickCity,
            icon: const Icon(Icons.search_rounded),
          ),
        ],
      ),
    );
  }

  Widget _offlineBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.5)),
      ),
      child: const Row(
        children: [
          Icon(Icons.wifi_off_rounded, color: Colors.white),
          SizedBox(width: 8),
          Expanded(
            child: Text('Offline — showing saved data',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _body(Weather? w, WeatherStyle style) {
    if (w == null) {
      if (_loading) {
        return const Center(
            child: CircularProgressIndicator(color: Colors.white));
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 64, color: Colors.white),
              const SizedBox(height: 16),
              Text(_error ?? 'No data',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16)),
              const SizedBox(height: 16),
              FilledButton(onPressed: _load, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (_offline) _offlineBanner(),
          if (_offline) const SizedBox(height: 12),
          CurrentCard(weather: w, style: style, fahrenheit: _fahrenheit),
          const SizedBox(height: 16),
          HourlyCard(hours: w.hours, fahrenheit: _fahrenheit),
          const SizedBox(height: 16),
          DailyCard(days: w.days, fahrenheit: _fahrenheit),
          const SizedBox(height: 16),
          if (_air != null) AirQualityCard(air: _air!),
          if (_air != null) const SizedBox(height: 16),
          DetailsGrid(weather: w, fahrenheit: _fahrenheit),
          const SizedBox(height: 16),
          Text(_updatedText(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 8),
          const Text('Weather data by Open-Meteo.com (CC BY 4.0)',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }
}
