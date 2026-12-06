import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../core/geo/geo_point.dart';
import 'osm_http.dart';

/// A place found by search or picked on the map.
class Place {
  const Place({required this.name, required this.point, this.address});

  /// Short name, e.g. "Faculty of Science".
  final String name;

  /// Longer description, e.g. "Faculty of Science, Matara, Sri Lanka".
  final String? address;

  final GeoPoint point;
}

/// Finds places by name and names a point on the map.
abstract class PlaceSearchService {
  Future<List<Place>> search(String query, {GeoPoint? near});

  /// A name for [point], or null when nothing useful is found.
  Future<Place?> reverse(GeoPoint point);
}

/// Uses the public Nominatim server (OpenStreetMap).
///
/// Its usage policy allows at most one request per second and no
/// search-as-you-type, so the UI only searches when the user submits.
class NominatimPlaceSearch implements PlaceSearchService {
  NominatimPlaceSearch({
    required this._client,
    this.baseUrl = 'https://nominatim.openstreetmap.org',
    RequestGate? gate,
  }) : _gate = gate ?? RequestGate();

  final http.Client _client;
  final String baseUrl;
  final RequestGate _gate;
  final _searchCache = <String, List<Place>>{};

  @override
  Future<List<Place>> search(String query, {GeoPoint? near}) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final cacheKey = q.toLowerCase();
    final cached = _searchCache[cacheKey];
    if (cached != null) return cached;

    final params = {
      'q': q,
      'format': 'jsonv2',
      'limit': '8',
      'addressdetails': '0',
      // Prefer places around the user without hiding the rest.
      if (near != null)
        'viewbox':
            '${near.lng - 0.5},${near.lat + 0.5},'
            '${near.lng + 0.5},${near.lat - 0.5}',
    };
    final uri = Uri.parse('$baseUrl/search').replace(queryParameters: params);
    final body = await _gate.run(() => osmGet(_client, uri));
    return _searchCache[cacheKey] = parseNominatimSearch(body);
  }

  @override
  Future<Place?> reverse(GeoPoint point) async {
    final uri = Uri.parse('$baseUrl/reverse').replace(
      queryParameters: {
        'lat': '${point.lat}',
        'lon': '${point.lng}',
        'format': 'jsonv2',
        'zoom': '18',
      },
    );
    final body = await _gate.run(() => osmGet(_client, uri));
    return parseNominatimReverse(body, point);
  }
}

/// Places from a Nominatim `/search?format=jsonv2` answer.
List<Place> parseNominatimSearch(String body) {
  final json = jsonDecode(body);
  if (json is! List) return const [];
  return [
    for (final item in json.whereType<Map>())
      if (_point(item) case final point?)
        Place(
          name: _shortName(item),
          address: item['display_name'] as String?,
          point: point,
        ),
  ];
}

/// A place from a Nominatim `/reverse?format=jsonv2` answer.
Place? parseNominatimReverse(String body, GeoPoint tapped) {
  final json = jsonDecode(body);
  if (json is! Map || json.containsKey('error')) return null;
  return Place(
    name: _shortName(json),
    address: json['display_name'] as String?,
    // Keep the exact spot the user tapped.
    point: tapped,
  );
}

GeoPoint? _point(Map item) {
  final lat = double.tryParse('${item['lat']}');
  final lng = double.tryParse('${item['lon']}');
  return lat == null || lng == null ? null : GeoPoint(lat, lng);
}

String _shortName(Map item) {
  final name = (item['name'] as String?)?.trim() ?? '';
  if (name.isNotEmpty) return name;
  final display = (item['display_name'] as String?) ?? '';
  return display.split(',').take(2).map((s) => s.trim()).join(', ');
}

final placeSearchServiceProvider = Provider<PlaceSearchService>((ref) {
  return NominatimPlaceSearch(client: ref.watch(httpClientProvider));
});
