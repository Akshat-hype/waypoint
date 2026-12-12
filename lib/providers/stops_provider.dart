import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/stop.dart';
import '../repositories/repositories.dart';
import 'repository_providers.dart';

/// Stops of one trip (family argument = tripId), ordered by position.
class StopsNotifier extends FamilyAsyncNotifier<List<Stop>, String> {
  StopRepository get _repo => ref.read(stopRepositoryProvider);

  @override
  Future<List<Stop>> build(String arg) => _repo.getByTrip(arg);

  Future<void> save(Stop stop) async {
    await _repo.save(stop);
    state = AsyncData(await _repo.getByTrip(arg));
  }

  Future<void> delete(String stopId) async {
    await _repo.delete(stopId);
    state = AsyncData(await _repo.getByTrip(arg));
  }

  Future<void> reorder(List<String> orderedIds) async {
    // optimistic update so the drag doesn't snap back
    final current = state.valueOrNull ?? const <Stop>[];
    final byId = {for (final s in current) s.id: s};
    final reordered = <Stop>[
      for (var i = 0; i < orderedIds.length; i++)
        if (byId[orderedIds[i]] != null)
          byId[orderedIds[i]]!.copyWith(position: i + 1),
    ];
    state = AsyncData(reordered);

    await _repo.reorder(arg, orderedIds);
    state = AsyncData(await _repo.getByTrip(arg));
  }
}

final stopsProvider =
    AsyncNotifierProvider.family<StopsNotifier, List<Stop>, String>(
        StopsNotifier.new);
