import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/utils/link_utils.dart';
import '../../../core/utils/trip_utils.dart';
import '../../../models/itinerary_item.dart';
import '../../../models/stop.dart';
import '../../../providers/attachments_provider.dart';
import '../../../providers/itinerary_provider.dart';
import '../../../providers/stops_provider.dart';
import '../../../shared/widgets/info_row.dart';
import '../../media/widgets/notes_section.dart';
import '../../media/widgets/photos_section.dart';

class StopDetailScreen extends ConsumerWidget {
  const StopDetailScreen({super.key, required this.tripId, required this.stopId});
  final String tripId;
  final String stopId;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, Stop stop) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this stop?'),
        content: Text('"${stop.name}" and its itinerary, notes and photos will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    final notifier = ref.read(stopsProvider(tripId).notifier);
    context.pop();
    await notifier.delete(stop.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stopsAsync = ref.watch(stopsProvider(tripId));

    return stopsAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) =>
          Scaffold(appBar: AppBar(), body: Center(child: Text('Something went wrong: $e'))),
      data: (stops) {
        final index = stops.indexWhere((s) => s.id == stopId);
        if (index < 0) {
          return Scaffold(appBar: AppBar(), body: const Center(child: Text('Stop not found')));
        }
        final stop = stops[index];
        return _Detail(
          tripId: tripId,
          stop: stop,
          number: index + 1,
          onEdit: () => context.push(Routes.editStop(tripId, stop.id)),
          onDelete: () => _confirmDelete(context, ref, stop),
        );
      },
    );
  }
}

class _Detail extends ConsumerWidget {
  const _Detail({
    required this.tripId,
    required this.stop,
    required this.number,
    required this.onEdit,
    required this.onDelete,
  });

  final String tripId;
  final Stop stop;
  final int number;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final itemsAsync = ref.watch(itineraryProvider(stop.id));
    final AttachTarget target = (tripId: tripId, stopId: stop.id, itemId: null);

    final transport = [
      if (stop.transportMode != null) stop.transportMode!.label,
      if (stop.transportNotes != null) stop.transportNotes!,
    ].join(' · ');

    final hasStay = stop.accommodationName != null ||
        stop.accommodationUrl != null ||
        stop.accommodationNotes != null;

    final rows = <Widget>[
      if (stop.arrivalAt != null)
        InfoRow(Icons.login, 'Arrive', formatDateTime(stop.arrivalAt!)),
      if (stop.departureAt != null)
        InfoRow(Icons.logout, 'Leave', formatDateTime(stop.departureAt!)),
      if (transport.isNotEmpty)
        InfoRow(stop.transportMode?.icon ?? Icons.route, 'Getting here', transport),
      if (hasStay)
        InfoRow(
          Icons.bed_outlined,
          'Accommodation',
          [
            stop.accommodationName ?? 'Booked stay',
            if (stop.accommodationNotes != null) stop.accommodationNotes!,
          ].join('\n'),
          extra: stop.accommodationUrl == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: InkWell(
                    onTap: () => openLink(context, stop.accommodationUrl!),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.open_in_new, size: 16, color: scheme.primary),
                          const SizedBox(width: 8),
                          Text('Open booking link',
                              style: text.bodyMedium?.copyWith(
                                  color: scheme.primary, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stop'),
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
              CircleAvatar(
                radius: 16,
                backgroundColor: scheme.secondary,
                child: Text('$number',
                    style: TextStyle(
                        color: scheme.onSecondary, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(stop.name,
                    style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          if (stop.address != null) ...[
            const SizedBox(height: 6),
            Text(stop.address!, style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: rows.isEmpty
                  ? Text(
                      'No details yet. Tap the pencil to add times, transport or accommodation.',
                      style: text.bodyMedium)
                  : Column(
                      children: [
                        for (var i = 0; i < rows.length; i++) ...[
                          if (i > 0) const Divider(height: 24),
                          rows[i],
                        ],
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Itinerary',
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          itemsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('Could not load activities: $e'),
            data: (items) => items.isEmpty
                ? _EmptyItinerary(
                    onAdd: () => context.push(Routes.newItem(tripId, stop.id)))
                : Column(
                    children: [
                      for (final item in items) ...[
                        _ItemCard(
                          item: item,
                          onTap: () =>
                              context.push(Routes.item(tripId, stop.id, item.id)),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: 24),
          PhotosSection(target: target),
          const SizedBox(height: 24),
          NotesSection(target: target),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.newItem(tripId, stop.id)),
        icon: const Icon(Icons.add_task),
        label: const Text('Add activity'),
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item, required this.onTap});
  final ItineraryItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final range = formatTimeRange(item.startAt, item.endAt);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.title,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              if (range != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.schedule, size: 16, color: muted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(range,
                          style: text.bodySmall?.copyWith(color: muted)),
                    ),
                  ],
                ),
              ],
              if (item.description != null) ...[
                const SizedBox(height: 8),
                Text(item.description!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyItinerary extends StatelessWidget {
  const _EmptyItinerary({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.checklist,
                size: 40, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text('No activities yet', style: text.titleSmall),
            const SizedBox(height: 4),
            Text('Plan what you will do here: sights, meals, tickets.',
                textAlign: TextAlign.center, style: text.bodyMedium),
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: onAdd, child: const Text('Add an activity')),
          ],
        ),
      ),
    );
  }
}
