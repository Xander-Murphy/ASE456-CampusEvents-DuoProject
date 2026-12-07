import 'dart:convert';

import 'package:campus_event_planner/models/geo_point.dart';
import 'package:campus_event_planner/services/place_search_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A trimmed-down copy of what Nominatim's search returns.
const String _response = '''[
  {
    "lat": "39.0331",
    "lon": "-84.4669",
    "name": "Steely Library",
    "display_name": "Steely Library, Nunn Drive, Highland Heights, Kentucky, United States"
  },
  {
    "lat": "39.0310",
    "lon": "-84.4640",
    "name": "",
    "display_name": "100 Nunn Drive, Highland Heights, Kentucky, United States"
  },
  {
    "lat": "not a number",
    "lon": "-84.4",
    "name": "Broken result",
    "display_name": "Broken"
  }
]''';

void main() {
  late http.Request lastRequest;

  NominatimPlaceSearch searchReturning(http.Response response) =>
      NominatimPlaceSearch(
        client: MockClient((request) async {
          lastRequest = request;
          return response;
        }),
      );

  test('turns search results into places, skipping broken ones', () async {
    final search =
        searchReturning(http.Response.bytes(utf8.encode(_response), 200));

    final results = await search.search('library');

    expect(results, hasLength(2));
    expect(results.first.name, 'Steely Library');
    expect(results.first.point, const GeoPoint(39.0331, -84.4669));
  });

  test('uses the start of the address when a place has no name', () async {
    final search =
        searchReturning(http.Response.bytes(utf8.encode(_response), 200));

    final results = await search.search('100 Nunn Drive');

    expect(results[1].name, '100 Nunn Drive');
    expect(results[1].address, startsWith('100 Nunn Drive, Highland Heights'));
  });

  test('identifies the app and prefers places near the map', () async {
    final search = searchReturning(http.Response('[]', 200));

    await search.search('library', near: const GeoPoint(39.03, -84.46));

    expect(lastRequest.headers['User-Agent'], NominatimPlaceSearch.userAgent);
    expect(lastRequest.url.host, 'nominatim.openstreetmap.org');
    expect(lastRequest.url.queryParameters['q'], 'library');
    expect(lastRequest.url.queryParameters['viewbox'], isNotNull);
  });

  test('an empty search does not call the server', () async {
    var called = false;
    final search = NominatimPlaceSearch(
      client: MockClient((_) async {
        called = true;
        return http.Response('[]', 200);
      }),
    );

    expect(await search.search('   '), isEmpty);
    expect(called, isFalse);
  });

  test('explains a server error', () {
    final search = searchReturning(http.Response('busy', 503));
    expect(search.search('library'), throwsA(isA<PlaceSearchException>()));
  });

  test('explains a network failure', () {
    final search = NominatimPlaceSearch(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    expect(search.search('library'), throwsA(isA<PlaceSearchException>()));
  });
}
