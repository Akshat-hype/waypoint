import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/place_search_service.dart';
import 'place_search_provider.dart';
import 'stops_provider.dart';
import 'trips_provider.dart';

/// Places that Nominatim found nothing for (don't ask again this session).
final _noResult = <String>{};

/// Quietly pins the trip start and any stop that has a name but no
/// coordinates, so every place shows up on the map. Watch it from the
/// screens that show the map. One lookup per second (Nominatim's limit);
/// each saved pin updates state, which re-runs this for the next place.
final autoPinProvider =
    FutureProvider.autoDispose.family<void, String>((ref, tripId) async {
  final trip = ref.watch(tripByIdProvider(tripId)).valueOrNull;
  final stops = ref.watch(stopsProvider(tripId)).valueOrNull;
  if (trip == null || stops == null) return;

  var disposed = false;
  ref.onDispose(() => disposed = true);

  final search = ref.read(placeSearchServiceProvider);
  final tripsNotifier = ref.read(tripsProvider.notifier);
  final stopsNotifier = ref.read(stopsProvider(tripId).notifier);

  var requests = 0;
  Future<PlaceResult?> lookup(String key, List<String> queries) async {
    if (_noResult.contains(key)) return null;
    for (final q in queries) {
      if (disposed) return null;
      if (requests++ > 0) {
        await Future.delayed(const Duration(milliseconds: 1100));
        if (disposed) return null;
      }
      try {
        final r = await search.search(q);
        if (r.isNotEmpty) return r.first;
      } catch (_) {
        return null; // offline or rate limited: try again next time
      }
    }
    _noResult.add(key);
    return null;
  }

  if (!trip.hasStartCoordinates) {
    final p = await lookup(
        't:${trip.id}:${trip.startLocationName}', [trip.startLocationName]);
    if (p != null && !disposed) {
      await tripsNotifier.save(trip.copyWith(startLat: p.lat, startLng: p.lng));
      return;
    }
  }

  for (final s in stops) {
    if (s.hasCoordinates) continue;
    final p = await lookup('s:${s.id}:${s.name}|${s.address ?? ''}', [
      if (s.address != null) '${s.name}, ${s.address}',
      s.name,
    ]);
    if (disposed) return;
    if (p != null) {
      await stopsNotifier.save(s.copyWith(lat: p.lat, lng: p.lng));
      return;
    }
  }
});
