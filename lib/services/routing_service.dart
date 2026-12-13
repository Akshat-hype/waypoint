import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

enum RouteProfile { car, bike, foot }

class RouteResult {
  const RouteResult({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
  });

  final List<LatLng> points; // follows the roads
  final double distanceMeters;
  final double durationSeconds;
}

/// UI depends on this interface only, so the provider can be swapped later.
abstract class RoutingService {
  /// Returns null if no route could be found (offline, no road link, ...).
  Future<RouteResult?> route(RouteProfile profile, LatLng from, LatLng to);
}

/// Free OSRM servers run by FOSSGIS (routing.openstreetmap.de): car, bike and
/// foot profiles, no API key. Fair-use only, so results are cached by the app.
class OsrmRoutingService implements RoutingService {
  OsrmRoutingService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _userAgent = 'Waypoint/1.0 (com.boardigital.waypoint)';

  String _server(RouteProfile p) => switch (p) {
        RouteProfile.car => 'routed-car',
        RouteProfile.bike => 'routed-bike',
        RouteProfile.foot => 'routed-foot',
      };

  @override
  Future<RouteResult?> route(RouteProfile profile, LatLng from, LatLng to) async {
    final coords =
        '${from.longitude},${from.latitude};${to.longitude},${to.latitude}';
    final uri = Uri.https(
      'routing.openstreetmap.de',
      '/${_server(profile)}/route/v1/driving/$coords',
      {'overview': 'full', 'geometries': 'geojson'},
    );

    try {
      final res = await _client
          .get(uri, headers: {'User-Agent': _userAgent})
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) return null;

      final json = jsonDecode(res.body) as Map<String, dynamic>;
      if (json['code'] != 'Ok') return null;

      final route = (json['routes'] as List).first as Map<String, dynamic>;
      final coordList =
          (route['geometry'] as Map<String, dynamic>)['coordinates'] as List;

      return RouteResult(
        points: coordList.map((c) {
          final l = c as List;
          return LatLng((l[1] as num).toDouble(), (l[0] as num).toDouble());
        }).toList(),
        distanceMeters: (route['distance'] as num).toDouble(),
        durationSeconds: (route['duration'] as num).toDouble(),
      );
    } catch (_) {
      return null;
    }
  }
}
