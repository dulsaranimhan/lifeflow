import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lifeflow/core/geo/geo_point.dart';
import 'package:lifeflow/services/location_service.dart';
import 'package:lifeflow/services/osm_http.dart';
import 'package:lifeflow/services/travel_time_service.dart';

class _FixedLocation implements LocationService {
  _FixedLocation(this.point);

  final GeoPoint? point;

  @override
  Future<GeoPoint> current() async =>
      point ?? (throw const LocationException(LocationProblem.denied));
}

const _home = GeoPoint(5.9485, 80.5353);
const _uni = GeoPoint(5.9381, 80.5761);

OsrmTravelTimeService _service(
  http.Client client, {
  GeoPoint? from = _home,
  DateTime Function()? clock,
}) => OsrmTravelTimeService(
  client: client,
  location: _FixedLocation(from),
  gate: RequestGate(gap: Duration.zero),
  clock: clock,
);

String _route(num seconds) =>
    '{"code":"Ok","routes":[{"duration":$seconds,"distance":5200}]}';

void main() {
  group('parseOsrmMinutes', () {
    test('rounds seconds up to whole minutes', () {
      expect(parseOsrmMinutes(_route(600)), 10);
      expect(parseOsrmMinutes(_route(601)), 11);
    });

    test('throws when there is no route', () {
      expect(
        () => parseOsrmMinutes('{"code":"NoRoute","routes":[]}'),
        throwsFormatException,
      );
    });
  });

  group('OsrmTravelTimeService', () {
    test('asks OSRM from the phone to the event', () async {
      late Uri asked;
      String? agent;
      final client = MockClient((request) async {
        asked = request.url;
        agent = request.headers['User-Agent'];
        return http.Response(_route(754), 200);
      });

      final minutes = await _service(client)
          .minutesTo(lat: _uni.lat, lng: _uni.lng);

      expect(minutes, 13);
      expect(asked.path, '/route/v1/driving/80.5353,5.9485;80.5761,5.9381');
      expect(agent, osmUserAgent);
    });

    test('uses the fallback without coordinates', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response(_route(60), 200);
      });
      expect(
        await _service(client).minutesTo(place: 'Library'),
        fallbackTravelMinutes,
      );
      expect(calls, 0);
    });

    test('uses the fallback when location is not allowed', () async {
      final client = MockClient((_) async => http.Response(_route(60), 200));
      expect(
        await _service(client, from: null).minutesTo(lat: 1, lng: 1),
        fallbackTravelMinutes,
      );
    });

    test('uses the fallback when the server fails', () async {
      final client = MockClient((_) async => http.Response('busy', 429));
      expect(
        await _service(client).minutesTo(lat: _uni.lat, lng: _uni.lng),
        fallbackTravelMinutes,
      );
    });

    test('is 0 when already at the place', () async {
      final client = MockClient((_) async => http.Response(_route(600), 200));
      expect(
        await _service(client).minutesTo(lat: _home.lat, lng: _home.lng),
        0,
      );
    });

    test('caches answers for a while', () async {
      var calls = 0;
      var now = DateTime(2026, 12, 7, 9);
      final client = MockClient((_) async {
        calls++;
        return http.Response(_route(600), 200);
      });
      final service = _service(client, clock: () => now);

      await service.minutesTo(lat: _uni.lat, lng: _uni.lng);
      await service.minutesTo(lat: _uni.lat, lng: _uni.lng);
      expect(calls, 1);

      now = now.add(const Duration(minutes: 16));
      await service.minutesTo(lat: _uni.lat, lng: _uni.lng);
      expect(calls, 2);
    });
  });
}
