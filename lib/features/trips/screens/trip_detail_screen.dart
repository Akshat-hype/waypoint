import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/utils/trip_utils.dart';
import '../../../models/stop.dart';
import '../../../models/trip.dart';
import '../../../providers/auto_pin_provider.dart';
import '../../../providers/stops_provider.dart';
import '../../../providers/trips_provider.dart';
import '../../map/widgets/trip_map_view.dart';
import '../../stops/widgets/reorder_stops_sheet.dart';
import '../../stops/widgets/stop_timeline.dart';
import '../widgets/status_chip.dart';

class TripDetailScreen extends ConsumerWidget {
  const TripDetailScreen({super.key, required this.tripId});
  final String tripId;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, Trip trip) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this trip?'),
        content: Text(
            '"${trip.title}" and all its stops, notes and photos will be removed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    final notifier = ref.read(tripsProvider.notifier);
    context.pop(); // leave first, then delete
    await notifier.delete(trip.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(tripByIdProvider(tripId));

    return async.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
          appBar: AppBar(), body: Center(child: Text('Something went wrong: $e'))),
      data: (trip) {
        if (trip == null) {
          return Scaffold(
              appBar: AppBar(), body: const Center(child: Text('Trip not found')));
        }
        return _Detail(
          trip: trip,
          onEdit: () => context.push(Routes.editTrip(trip.id)),
          onDelete: () => _confirmDelete(context, ref, trip),
        );
      },
    );
  }
}

class _Detail extends ConsumerWidget {
  const _Detail({required this.trip, required this.onEdit, required this.onDelete});

  final Trip trip;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final days = trip.durationDays;
    ref.watch(autoPinProvider(trip.id)); // pins unpinned places in the background
    final stopsAsync = ref.watch(stopsProvider(trip.id));
    final stops = stopsAsync.valueOrNull ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip'),
        actions: [
          IconButton(
              tooltip: 'Edit', onPressed: onEdit, icon: const Icon(Icons.edit_outlined)),
          IconButton(
              tooltip: 'Delete',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(trip.title,
                    style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 8),
              StatusChip(trip.status),
            ],
          ),
          if (trip.description != null) ...[
            const SizedBox(height: 8),
            Text(trip.description!, style: text.bodyLarge),
          ],
          const SizedBox(height: 8),
          Text(
            '${formatDateRange(trip.startAt, trip.endAt)} · $days ${days == 1 ? 'day' : 'days'}'
            '${stops.isEmpty ? '' : ' · ${stops.length} ${stops.length == 1 ? 'stop' : 'stops'}'}',
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          _MapPreview(
            trip: trip,
            stops: stops,
            onOpen: () => context.push(Routes.tripMap(trip.id)),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text('Timeline',
                    style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
              if (stops.length >= 2)
                IconButton(
                  tooltip: 'Reorder stops',
                  icon: const Icon(Icons.swap_vert),
                  onPressed: () => showReorderStopsSheet(context, trip.id),
                ),
            ],
          ),
          const SizedBox(height: 8),
          stopsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('Could not load stops: $e'),
            data: (stops) => stops.isEmpty
                ? _EmptyStops(onAdd: () => context.push(Routes.newStop(trip.id)))
                : StopTimeline(
                    trip: trip,
                    stops: stops,
                    onStopTap: (s) => context.push(Routes.editStop(trip.id, s.id)),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.newStop(trip.id)),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Add stop'),
      ),
    );
  }
}

class _EmptyStops extends StatelessWidget {
  const _EmptyStops({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.pin_drop_outlined,
                size: 40, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text('No stops yet', style: text.titleSmall),
            const SizedBox(height: 4),
            Text('Add the places you will visit along the way.',
                textAlign: TextAlign.center, style: text.bodyMedium),
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: onAdd, child: const Text('Add your first stop')),
          ],
        ),
      ),
    );
  }
}

class _MapPreview extends StatelessWidget {
  const _MapPreview({required this.trip, required this.stops, required this.onOpen});

  final Trip trip;
  final List<Stop> stops;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 220,
        child: Stack(
          children: [
            Positioned.fill(
              child: TripMapView(trip: trip, stops: stops, interactive: false),
            ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(onTap: onOpen),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: scheme.surface.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.open_in_full, size: 14, color: scheme.primary),
                      const SizedBox(width: 6),
                      Text('Open map',
                          style: Theme.of(context).textTheme.labelMedium),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
