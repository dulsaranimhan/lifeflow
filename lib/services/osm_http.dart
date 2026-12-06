import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

/// Identifies the app to the free OpenStreetMap services (Nominatim, OSRM,
/// map tiles). Their usage policies ask for a real User-Agent.
const osmUserAgent = 'LifeFlow/1.0 (student planner app)';

/// Package name sent with map tile requests.
const osmTilePackageName = 'lk.ac.ruh.lifeflow';

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// Spaces requests to one public service at least [gap] apart, as the
/// OpenStreetMap services allow about one request per second.
class RequestGate {
  RequestGate({this.gap = const Duration(milliseconds: 1100)});

  final Duration gap;
  Future<void> _last = Future.value();

  /// Runs [request] after the previous one plus [gap].
  Future<T> run<T>(Future<T> Function() request) {
    final previous = _last;
    final done = Completer<void>();
    _last = done.future;
    return previous.then((_) async {
      try {
        return await request();
      } finally {
        Future.delayed(gap, done.complete);
      }
    });
  }
}

/// GET [uri] with the app's User-Agent; throws on a non-200 answer.
Future<String> osmGet(http.Client client, Uri uri) async {
  final response = await client
      .get(uri, headers: {'User-Agent': osmUserAgent, 'Accept-Language': 'en'})
      .timeout(const Duration(seconds: 10));
  if (response.statusCode != 200) {
    throw http.ClientException('HTTP ${response.statusCode}', uri);
  }
  return response.body;
}
