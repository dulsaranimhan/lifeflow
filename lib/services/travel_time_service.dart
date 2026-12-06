import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../core/geo/geo_point.dart';
import 'location_service.dart';
import 'osm_http.dart';

/// Minutes used when the real travel time can't be worked out.
const fallbackTravelMinutes = 20;

/// Estimates how long it takes to travel from the user's current location.
abstract class TravelTimeService {
  /// Travel time in whole minutes to a place, given by coordinates and/or
  /// a place name.
  Future<int> minutesTo({double? lat, double? lng, String? place});
}

/// Always returns a fixed travel time. Used as the fallback and in tests.
class FakeTravelTimeService implements TravelTimeService {
  const FakeTravelTimeService({this.minutes = fallbackTravelMinutes});

  final int minutes;

  @override
  Future<int> minutesTo({double? lat, double? lng, String? place}) async =>
      minutes;
}

/// Driving time from the phone's location using the public OSRM server
/// (OpenStreetMap data, no API key).
///
/// Falls back to [fallbackMinutes] when the place has no coordinates, the
/// location is not available or the server can't be reached. Answers are
/// cached for [cacheFor] so the public server is not asked again and again.
class OsrmTravelTimeService implements TravelTimeService {
  OsrmTravelTimeService({
    required this._client,
    required this._location,
    this.baseUrl = 'https://router.project-osrm.org',
    this.fallbackMinutes = fallbackTravelMinutes,
    this.cacheFor = const Duration(minutes: 15),
    RequestGate? gate,
    DateTime Function()? clock,
  }) : _gate = gate ?? RequestGate(),
       _clock = clock ?? DateTime.now;

  final http.Client _client;
  final LocationService _location;
  final String baseUrl;
  final int fallbackMinutes;
  final Duration cacheFor;
  final RequestGate _gate;
  final DateTime Function() _clock;

  final _cache = <(GeoPoint, GeoPoint), (int, DateTime)>{};
  final _pending = <(GeoPoint, GeoPoint), Future<int>>{};

  /// Closer than this counts as already there.
  static const _nearbyMetres = 100.0;

  @override
  Future<int> minutesTo({double? lat, double? lng, String? place}) async {
    if (lat == null || lng == null) return fallbackMinutes;
    final GeoPoint from;
    try {
      from = await _location.current();
    } catch (_) {
      return fallbackMinutes;
    }
    final to = GeoPoint(lat, lng);
    if (from.distanceTo(to) < _nearbyMetres) return 0;

    final key = (from.rounded(), to.rounded(4));
    final hit = _cache[key];
    if (hit != null && _clock().difference(hit.$2) < cacheFor) return hit.$1;

    return _pending[key] ??= _fetch(from, to)
        .then((minutes) {
          _cache[key] = (minutes, _clock());
          return minutes;
        })
        .catchError((Object error) {
          debugPrint('Travel time unavailable: $error');
          return fallbackMinutes;
        })
        .whenComplete(() {
          _pending.remove(key);
        });
  }

  Future<int> _fetch(GeoPoint from, GeoPoint to) {
    final uri = Uri.parse(
      '$baseUrl/route/v1/driving/'
      '${from.lng},${from.lat};${to.lng},${to.lat}'
      '?overview=false&alternatives=false&steps=false',
    );
    return _gate.run(() async => parseOsrmMinutes(await osmGet(_client, uri)));
  }
}

/// Reads the route duration from an OSRM `route` answer, in whole minutes
/// (rounded up). Throws a [FormatException] when there is no route.
int parseOsrmMinutes(String body) {
  final json = jsonDecode(body);
  if (json is! Map || json['code'] != 'Ok') {
    throw FormatException('No route: ${json is Map ? json['code'] : body}');
  }
  final routes = json['routes'];
  if (routes is! List || routes.isEmpty) {
    throw const FormatException('No route found');
  }
  final seconds = (routes.first as Map)['duration'];
  if (seconds is! num) throw const FormatException('Missing duration');
  return (seconds / 60).ceil();
}

final travelTimeServiceProvider = Provider<TravelTimeService>((ref) {
  return OsrmTravelTimeService(
    client: ref.watch(httpClientProvider),
    location: ref.watch(locationServiceProvider),
  );
});
