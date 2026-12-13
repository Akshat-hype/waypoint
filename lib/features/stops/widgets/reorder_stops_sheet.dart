import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/stops_provider.dart';

Future<void> showReorderStopsSheet(BuildContext context, String tripId) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ReorderStopsSheet(tripId: tripId),
  );
}

class _ReorderStopsSheet extends ConsumerWidget {
  const _ReorderStopsSheet({required this.tripId});
  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stops = ref.watch(stopsProvider(tripId)).valueOrNull ?? const [];

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Reorder stops',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ReorderableListView.builder(
                shrinkWrap: true,
                itemCount: stops.length,
                onReorder: (oldIndex, newIndex) {
                  if (newIndex > oldIndex) newIndex -= 1;
                  final ids = stops.map((s) => s.id).toList();
                  ids.insert(newIndex, ids.removeAt(oldIndex));
                  ref.read(stopsProvider(tripId).notifier).reorder(ids);
                },
                itemBuilder: (context, i) => ListTile(
                  key: ValueKey(stops[i].id),
                  leading: CircleAvatar(radius: 14, child: Text('${i + 1}')),
                  title: Text(stops[i].name),
                  trailing: const Icon(Icons.drag_handle),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
