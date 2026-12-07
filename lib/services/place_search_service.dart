import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/geo_point.dart';

/// One match from a place search.
class PlaceResult {
  const PlaceResult({
    required this.name,
    required this.address,
    required this.point,
  });

  /// A short name, e.g. "Steely Library".
  final String name;

  /// The full address the search service returned.
  final String address;
  final GeoPoint point;
}

/// A problem searching, worded so it can be shown to the student.
class PlaceSearchException implements Exception {
  const PlaceSearchException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Finds places by name. The map screen depends on this interface, not on
/// a particular search provider (Dependency Inversion), so tests use a fake
/// and a different provider could be swapped in later.
abstract interface class PlaceSearchService {
  /// Up to a few matches for [query]. [near] puts nearby places first.
  /// Throws [PlaceSearchException] if the search can't be done.
  Future<List<PlaceResult>> search(String query, {GeoPoint? near});
}

/// Searches OpenStreetMap's free Nominatim service. No API key is needed.
///
/// Nominatim's usage policy asks apps to identify themselves with a
/// User-Agent, to search only when the user submits (not on every
/// keystroke), and to keep to about one search per second. The map screen
/// searches only when the student presses search.
class NominatimPlaceSearch implements PlaceSearchService {
  NominatimPlaceSearch({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  static const String _host = 'nominatim.openstreetmap.org';
  static const String userAgent =
      'CampusEventPlanner/1.0 (Flutter student project)';
  static const int _maxResults = 5;

  /// How far around [search]'s `near` point to prefer results, in degrees
  /// (about 20 km), so "Library" finds the one on campus first.
  static const double _nearbySpan = 0.2;

  @override
  Future<List<PlaceResult>> search(String query, {GeoPoint? near}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    final uri = Uri.https(_host, '/search', {
      'q': trimmed,
      'format': 'jsonv2',
      'limit': '$_maxResults',
      if (near != null)
        'viewbox': '${near.longitude - _nearbySpan},'
            '${near.latitude + _nearbySpan},'
            '${near.longitude + _nearbySpan},'
            '${near.latitude - _nearbySpan}',
    });

    final http.Response response;
    try {
      response = await _client
          .get(uri, headers: {'User-Agent': userAgent})
          .timeout(const Duration(seconds: 15));
    } on Exception {
      throw const PlaceSearchException(
          "Couldn't search right now. Check your internet connection.");
    }
    if (response.statusCode != 200) {
      throw PlaceSearchException(
          'Search failed (${response.statusCode}). Try again in a moment.');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) return [];
    final results = <PlaceResult>[];
    for (final item in decoded) {
      if (item is Map<String, dynamic>) {
        final result = _toResult(item);
        if (result != null) results.add(result);
      }
    }
    return results;
  }

  static PlaceResult? _toResult(Map<String, dynamic> item) {
    final latitude = double.tryParse('${item['lat']}');
    final longitude = double.tryParse('${item['lon']}');
    if (latitude == null || longitude == null) return null;

    final address = item['display_name'] as String? ?? '';
    final name = item['name'] as String? ?? '';
    return PlaceResult(
      // Nominatim leaves "name" empty for plain addresses; use the first
      // part of the address instead.
      name: name.isNotEmpty ? name : address.split(',').first.trim(),
      address: address,
      point: GeoPoint(latitude, longitude),
    );
  }
}
