import 'dart:async';

import 'package:flutter/material.dart';

import 'models.dart';
import 'storage.dart';
import 'weather_service.dart';

class SearchScreen extends StatefulWidget {
  final List<City> favourites;

  const SearchScreen({super.key, required this.favourites});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _service = WeatherService();
  Timer? _debounce;
  List<City> _results = [];
  List<City> _favourites = [];
  bool _loading = false;
  String _query = '';
  String _message = 'Type at least 2 letters';
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _favourites = List<City>.from(widget.favourites);
  }

  bool _sameCity(City a, City b) =>
      a.name == b.name &&
      (a.lat - b.lat).abs() < 0.01 &&
      (a.lon - b.lon).abs() < 0.01;

  Future<void> _removeFavourite(City city) async {
    final list = List<City>.from(_favourites)
      ..removeWhere((c) => _sameCity(c, city));
    setState(() => _favourites = list);
    await Storage.saveFavourites(list);
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    final query = text.trim();
    final request = ++_request;
    setState(() => _query = query);
    if (query.length < 2) {
      setState(() {
        _results = [];
        _loading = false;
        _message = 'Type at least 2 letters';
      });
      return;
    }
    // Wait until typing pauses before calling the API.
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      if (!mounted || request != _request) return;
      setState(() => _loading = true);
      var results = <City>[];
      var message = 'No city found';
      try {
        results = await _service.search(query);
      } catch (_) {
        message = 'Search failed. Check your internet.';
      }
      if (!mounted || request != _request) return;
      setState(() {
        _results = results;
        _message = message;
        _loading = false;
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searching = _query.length >= 2;
    return Scaffold(
      backgroundColor: const Color(0xFF0B1026),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
          ),
          child: TextField(
            autofocus: true,
            textInputAction: TextInputAction.search,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Search city...',
              hintStyle: TextStyle(color: Colors.white54),
              prefixIcon: Icon(Icons.search_rounded, color: Colors.white70),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 12),
            ),
            onChanged: _onChanged,
          ),
        ),
      ),
      body: Column(
        children: [
          if (_loading) const LinearProgressIndicator(),
          Expanded(
            child: searching
                ? (_results.isEmpty && !_loading
                    ? Center(child: Text(_message))
                    : ListView.builder(
                        itemCount: _results.length,
                        itemBuilder: (context, i) {
                          final city = _results[i];
                          return ListTile(
                            leading:
                                const Icon(Icons.location_on_outlined),
                            title: Text(city.name),
                            subtitle: Text(city.region),
                            onTap: () => Navigator.pop(context, city),
                          );
                        },
                      ))
                : ListView(
                    children: [
                      if (_favourites.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                          child: Text('FAVOURITES',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Colors.grey)),
                        ),
                        for (final city in _favourites)
                          ListTile(
                            leading: const Icon(Icons.favorite_rounded,
                                color: Colors.redAccent),
                            title: Text(city.name),
                            subtitle: Text(city.region),
                            trailing: IconButton(
                              tooltip: 'Remove',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => _removeFavourite(city),
                            ),
                            onTap: () => Navigator.pop(context, city),
                          ),
                      ] else
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(
                            child: Text(
                                'Type at least 2 letters to search.\nTap the heart on the home screen to save a favourite city.',
                                textAlign: TextAlign.center),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
