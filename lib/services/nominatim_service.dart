import 'dart:convert';

import 'package:http/http.dart' as http;

import 'place_search_service.dart';

/// Free OpenStreetMap geocoder. Usage policy: max 1 request/second and a
/// real User-Agent, so the UI searches on submit (never on every keystroke).
class NominatimService implements PlaceSearchService {
  NominatimService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _userAgent = 'Waypoint/1.0 (com.boardigital.waypoint)';

  @override
  Future<List<PlaceResult>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];

    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': q,
      'format': 'jsonv2',
      'limit': '8',
    });

    final res = await _client.get(uri, headers: {
      'User-Agent': _userAgent,
      'Accept-Language': 'en',
    }).timeout(const Duration(seconds: 10));

    if (res.statusCode != 200) {
      throw Exception('Search failed (${res.statusCode})');
    }

    final list = jsonDecode(res.body) as List<dynamic>;
    return list.map((e) {
      final m = e as Map<String, dynamic>;
      final display = (m['display_name'] as String?) ?? '';
      final name = ((m['name'] as String?) ?? '').trim();
      return PlaceResult(
        name: name.isNotEmpty ? name : display.split(',').first.trim(),
        displayName: display,
        lat: double.parse(m['lat'] as String),
        lng: double.parse(m['lon'] as String),
      );
    }).toList();
  }
}
