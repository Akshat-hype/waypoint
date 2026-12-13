import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/utils/trip_utils.dart';
import '../../../models/itinerary_item.dart';
import '../../../providers/attachments_provider.dart';
import '../../../providers/itinerary_provider.dart';
import '../../media/widgets/notes_section.dart';
import '../../media/widgets/photos_section.dart';

class ItineraryItemDetailScreen extends ConsumerWidget {
  const ItineraryItemDetailScreen({
    super.key,
    required this.tripId,
    required this.stopId,
    required this.itemId,
  });

  final String tripId;
  final String stopId;
  final String itemId;

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, ItineraryItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this activity?'),
        content: Text('"${item.title}" and its notes and photos will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    final notifier = ref.read(itineraryProvider(stopId).notifier);
    context.pop();
    await notifier.delete(item.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(itineraryProvider(stopId));

    return async.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) =>
          Scaffold(appBar: AppBar(), body: Center(child: Text('Something went wrong: $e'))),
      data: (items) {
        final item = items.where((i) => i.id == itemId).firstOrNull;
        if (item == null) {
          return Scaffold(appBar: AppBar(), body: const Center(child: Text('Activity not found')));
        }

        final text = Theme.of(context).textTheme;
        final muted = Theme.of(context).colorScheme.onSurfaceVariant;
        final range = formatTimeRange(item.startAt, item.endAt);
        final AttachTarget target = (tripId: tripId, stopId: null, itemId: item.id);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Activity'),
            actions: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => context.push(Routes.editItem(tripId, stopId, item.id)),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _confirmDelete(context, ref, item),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Text(item.title,
                  style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              if (range != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.schedule, size: 18, color: muted),
                    const SizedBox(width: 8),
                    Expanded(child: Text(range, style: text.bodyMedium?.copyWith(color: muted))),
                  ],
                ),
              ],
              if (item.description != null) ...[
                const SizedBox(height: 16),
                Text(item.description!, style: text.bodyLarge),
              ],
              const SizedBox(height: 24),
              PhotosSection(target: target),
              const SizedBox(height: 24),
              NotesSection(target: target),
            ],
          ),
        );
      },
    );
  }
}
