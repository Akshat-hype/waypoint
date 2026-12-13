import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/place_search_provider.dart';
import '../../services/place_search_service.dart';

/// Opens a search sheet and returns the chosen place (or null if dismissed).
Future<PlaceResult?> showPlacePicker(BuildContext context,
    {String initialQuery = ''}) {
  return showModalBottomSheet<PlaceResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _PlacePickerSheet(initialQuery: initialQuery),
  );
}

/// "Find on map" button, or a "Pinned on map" chip once a place is chosen.
class LocationPickerRow extends StatelessWidget {
  const LocationPickerRow({
    super.key,
    required this.located,
    required this.onPick,
    this.onClear,
  });

  final bool located;
  final VoidCallback onPick;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: located
          ? InputChip(
              avatar: const Icon(Icons.place, size: 18),
              label: const Text('Pinned on map'),
              onPressed: onPick,
              onDeleted: onClear,
              deleteButtonTooltipMessage: 'Remove pin',
            )
          : OutlinedButton.icon(
              onPressed: onPick,
              icon: const Icon(Icons.search),
              label: const Text('Find on map'),
            ),
    );
  }
}

class _PlacePickerSheet extends ConsumerStatefulWidget {
  const _PlacePickerSheet({required this.initialQuery});
  final String initialQuery;

  @override
  ConsumerState<_PlacePickerSheet> createState() => _PlacePickerSheetState();
}

class _PlacePickerSheetState extends ConsumerState<_PlacePickerSheet> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialQuery);
  List<PlaceResult>? _results;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final q = _controller.text.trim();
    if (q.isEmpty || _loading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await ref.read(placeSearchServiceProvider).search(q);
      if (!mounted) return;
      setState(() => _results = r);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = "Couldn't search. Check your connection and try again.");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _body(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    Widget centered(String msg) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(msg, textAlign: TextAlign.center, style: TextStyle(color: muted)),
          ),
        );

    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return centered(_error!);
    final results = _results;
    if (results == null) {
      return centered('Search a city, landmark or address, then tap a result.');
    }
    if (results.isEmpty) return centered('No places found. Try a different spelling.');

    return ListView.separated(
      itemCount: results.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final p = results[i];
        return ListTile(
          leading: const Icon(Icons.place_outlined),
          title: Text(p.name),
          subtitle: Text(p.displayName, maxLines: 2, overflow: TextOverflow.ellipsis),
          onTap: () => Navigator.pop(context, p),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height;
    final kb = MediaQuery.viewInsetsOf(context).bottom;
    final height = math.min(h * 0.75, math.max(240.0, h - kb - 100));

    return Padding(
      padding: EdgeInsets.only(bottom: kb),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _controller,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  hintText: 'Search places',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    tooltip: 'Search',
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: _search,
                  ),
                ),
              ),
            ),
            Expanded(child: _body(context)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text('Search by OpenStreetMap Nominatim',
                  style: Theme.of(context).textTheme.labelSmall),
            ),
          ],
        ),
      ),
    );
  }
}
