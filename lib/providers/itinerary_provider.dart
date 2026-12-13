import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/itinerary_item.dart';
import '../repositories/repositories.dart';
import 'repository_providers.dart';

/// Timed items first (by start time), then untimed ones in creation order.
List<ItineraryItem> sortItems(List<ItineraryItem> items) {
  final sorted = [...items];
  sorted.sort((a, b) {
    final x = a.startAt, y = b.startAt;
    if (x != null && y != null) return x.compareTo(y);
    if (x != null) return -1;
    if (y != null) return 1;
    return a.createdAt.compareTo(b.createdAt);
  });
  return sorted;
}

/// Itinerary items of one stop (family argument = stopId).
class ItineraryNotifier extends FamilyAsyncNotifier<List<ItineraryItem>, String> {
  ItineraryRepository get _repo => ref.read(itineraryRepositoryProvider);

  @override
  Future<List<ItineraryItem>> build(String arg) async =>
      sortItems(await _repo.getByStop(arg));

  Future<void> save(ItineraryItem item) async {
    await _repo.save(item);
    state = AsyncData(sortItems(await _repo.getByStop(arg)));
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    state = AsyncData(sortItems(await _repo.getByStop(arg)));
  }
}

final itineraryProvider = AsyncNotifierProvider.family<ItineraryNotifier,
    List<ItineraryItem>, String>(ItineraryNotifier.new);
