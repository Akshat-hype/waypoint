import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/utils/trip_utils.dart';
import '../../../models/trip.dart';
import '../../../providers/trips_provider.dart';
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

class _Detail extends StatelessWidget {
  const _Detail({required this.trip, required this.onEdit, required this.onDelete});

  final Trip trip;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final days = trip.durationDays;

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
        padding: const EdgeInsets.all(16),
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
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _InfoRow(Icons.trip_origin, 'Starts from', trip.startLocationName),
                  const Divider(height: 24),
                  _InfoRow(Icons.flight_takeoff, 'Departs', formatDateTime(trip.startAt)),
                  const SizedBox(height: 12),
                  _InfoRow(Icons.flight_land, 'Ends', formatDateTime(trip.endAt)),
                  const Divider(height: 24),
                  _InfoRow(Icons.schedule, 'Duration', '$days ${days == 1 ? 'day' : 'days'}'),
                ],
              ),
            ),
          ),
          if (trip.description != null) ...[
            const SizedBox(height: 16),
            Text(trip.description!, style: text.bodyLarge),
          ],
          const SizedBox(height: 24),
          Text('Timeline',
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.pin_drop_outlined, size: 40, color: scheme.primary),
                  const SizedBox(height: 12),
                  Text('No stops yet', style: text.titleSmall),
                  const SizedBox(height: 4),
                  Text('Add the places you will visit along the way.',
                      textAlign: TextAlign.center, style: text.bodyMedium),
                  const SizedBox(height: 16),
                  const FilledButton.tonal(onPressed: null, child: Text('Add stop')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: muted),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(color: muted)),
              const SizedBox(height: 2),
              Text(value, style: Theme.of(context).textTheme.bodyLarge),
            ],
          ),
        ),
      ],
    );
  }
}
