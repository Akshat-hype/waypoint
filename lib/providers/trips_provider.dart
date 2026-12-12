import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/trip.dart';
import 'repository_providers.dart';

class TripsNotifier extends AsyncNotifier<List<Trip>> {
  @override
  Future<List<Trip>> build() => ref.read(tripRepositoryProvider).getAll();

  Future<void> save(Trip trip) async {
    final repo = ref.read(tripRepositoryProvider);
    await repo.save(trip);
    state = AsyncData(await repo.getAll());
  }

  Future<void> delete(String id) async {
    final repo = ref.read(tripRepositoryProvider);
    await repo.delete(id);
    state = AsyncData(await repo.getAll());
  }
}

final tripsProvider =
    AsyncNotifierProvider<TripsNotifier, List<Trip>>(TripsNotifier.new);

/// A single trip, derived from the list so edits show up everywhere.
final tripByIdProvider = Provider.family<AsyncValue<Trip?>, String>((ref, id) {
  return ref
      .watch(tripsProvider)
      .whenData((list) => list.where((t) => t.id == id).firstOrNull);
});
