import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../models/stop.dart';
import '../models/transport_mode.dart';
import '../models/trip.dart';
import '../services/routing_service.dart';
import 'stops_provider.dart';
import 'trips_provider.dart';

final routingServiceProvider =
    Provider<RoutingService>((ref) => OsrmRoutingService());

/// One leg of the journey: previous pinned place -> this pinned stop.
class LegPlan {
  const LegPlan({
    required this.from,
    required this.to,
    required this.mode,
    required this.profile,
  });

  final LatLng from;
  final LatLng to;
  final TransportMode? mode;

  /// null = not a road journey (train, flight, ferry, other): straight line.
  final RouteProfile? profile;

  String get key => '${profile?.name}|'
      '${from.latitude.toStringAsFixed(5)},${from.longitude.toStringAsFixed(5)}|'
      '${to.latitude.toStringAsFixed(5)},${to.longitude.toStringAsFixed(5)}';
}

/// Car and bus follow roads by car; bike and walk use their own profiles;
/// no mode chosen yet defaults to car. Others can't be routed on roads.
RouteProfile? profileFor(TransportMode? mode) => switch (mode) {
      null => RouteProfile.car,
      TransportMode.car || TransportMode.bus => RouteProfile.car,
      TransportMode.bike => RouteProfile.bike,
      TransportMode.walk => RouteProfile.foot,
      TransportMode.train ||
      TransportMode.flight ||
      TransportMode.ferry ||
      TransportMode.other =>
        null,
    };

List<LegPlan> planLegs(Trip trip, List<Stop> stops) {
  final pins = <({LatLng point, Stop? stop})>[
    if (trip.hasStartCoordinates)
      (point: LatLng(trip.startLat!, trip.startLng!), stop: null),
    for (final s in stops)
      if (s.hasCoordinates) (point: LatLng(s.lat!, s.lng!), stop: s),
  ];

  return [
    for (var i = 1; i < pins.length; i++)
      LegPlan(
        from: pins[i - 1].point,
        to: pins[i].point,
        mode: pins[i].stop?.transportMode,
        profile: profileFor(pins[i].stop?.transportMode),
      ),
  ];
}

/// Routes already fetched this session (keyed by LegPlan.key).
final _routeCache = <String, RouteResult>{};

/// Real road routes for the trip: LegPlan.key -> points along the roads.
/// Legs that can't be routed (or fail) are simply missing from the map and
/// the map view draws them as straight lines instead.
final tripRoutesProvider = FutureProvider.autoDispose
    .family<Map<String, List<LatLng>>, String>((ref, tripId) async {
  final trip = ref.watch(tripByIdProvider(tripId)).valueOrNull;
  final stops = ref.watch(stopsProvider(tripId)).valueOrNull;
  if (trip == null || stops == null) return const {};

  final service = ref.read(routingServiceProvider);
  final result = <String, List<LatLng>>{};

  for (final plan in planLegs(trip, stops)) {
    final profile = plan.profile;
    if (profile == null) continue;

    final cached = _routeCache[plan.key];
    if (cached != null) {
      result[plan.key] = cached.points;
      continue;
    }

    final r = await service.route(profile, plan.from, plan.to);
    if (r != null) {
      _routeCache[plan.key] = r;
      result[plan.key] = r.points;
    }
  }
  return result;
});
