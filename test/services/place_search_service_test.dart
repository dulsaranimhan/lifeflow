import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lifeflow/core/geo/geo_point.dart';
import 'package:lifeflow/services/osm_http.dart';
import 'package:lifeflow/services/place_search_service.dart';

const _searchBody = '''
[
  {"lat":"5.9381","lon":"80.5761","name":"Faculty of Science",
   "display_name":"Faculty of Science, Wellamadama, Matara, Sri Lanka"},
  {"lat":"5.95","lon":"80.54","name":"",
   "display_name":"Galle Road, Matara, Southern Province, Sri Lanka"},
  {"lat":"bad","lon":"80.54","name":"Broken"}
]
''';

void main() {
  test('parseNominatimSearch reads names and points', () {
    final places = parseNominatimSearch(_searchBody);
    expect(places, hasLength(2));
    expect(places.first.name, 'Faculty of Science');
    expect(places.first.point, const GeoPoint(5.9381, 80.5761));
    // Falls back to the start of the address when there is no name.
    expect(places[1].name, 'Galle Road, Matara');
  });

  test('parseNominatimReverse keeps the tapped point', () {
    const tapped = GeoPoint(5.9, 80.5);
    final place = parseNominatimReverse(
      '{"lat":"5.91","lon":"80.51","name":"Library",'
      '"display_name":"Library, Matara"}',
      tapped,
    );
    expect(place?.name, 'Library');
    expect(place?.point, tapped);
    expect(
      parseNominatimReverse('{"error":"Unable to geocode"}', tapped),
      null,
    );
  });

  test('search sends the user agent and caches by query', () async {
    var calls = 0;
    late http.Request last;
    final client = MockClient((request) async {
      calls++;
      last = request;
      return http.Response(_searchBody, 200);
    });
    final search = NominatimPlaceSearch(
      client: client,
      gate: RequestGate(gap: Duration.zero),
    );

    await search.search('Faculty of Science');
    await search.search('  faculty of science ');

    expect(calls, 1);
    expect(last.url.path, '/search');
    expect(last.url.queryParameters['q'], 'Faculty of Science');
    expect(last.headers['User-Agent'], osmUserAgent);
    expect(await search.search('   '), isEmpty);
  });

  test('RequestGate runs requests one after another', () async {
    final gate = RequestGate(gap: const Duration(milliseconds: 20));
    final started = <int>[];
    final watch = Stopwatch()..start();
    await Future.wait([
      for (var i = 0; i < 3; i++)
        gate.run(() async => started.add(watch.elapsedMilliseconds)),
    ]);
    expect(started[1] - started[0], greaterThanOrEqualTo(18));
    expect(started[2] - started[1], greaterThanOrEqualTo(18));
  });
}
