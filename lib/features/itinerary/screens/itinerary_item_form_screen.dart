import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../models/itinerary_item.dart';
import '../../../providers/itinerary_provider.dart';
import '../../../providers/stops_provider.dart';
import '../../../shared/widgets/date_time_field.dart';

/// Add an activity to a stop (itemId == null) or edit one.
class ItineraryItemFormScreen extends ConsumerStatefulWidget {
  const ItineraryItemFormScreen({
    super.key,
    required this.tripId,
    required this.stopId,
    this.itemId,
  });

  final String tripId;
  final String stopId;
  final String? itemId;

  @override
  ConsumerState<ItineraryItemFormScreen> createState() =>
      _ItineraryItemFormScreenState();
}

class _ItineraryItemFormScreenState
    extends ConsumerState<ItineraryItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();

  DateTime? _startAt;
  DateTime? _endAt;
  DateTime? _stopArrival;
  ItineraryItem? _existing;
  String? _dateError;
  bool _saving = false;

  bool get _isEdit => widget.itemId != null;

  @override
  void initState() {
    super.initState();
    final stops = ref.read(stopsProvider(widget.tripId)).valueOrNull ?? const [];
    _stopArrival =
        stops.where((s) => s.id == widget.stopId).firstOrNull?.arrivalAt;

    if (_isEdit) {
      _existing = ref
          .read(itineraryProvider(widget.stopId))
          .valueOrNull
          ?.where((i) => i.id == widget.itemId)
          .firstOrNull;
    }

    final item = _existing;
    if (item != null) {
      _title.text = item.title;
      _description.text = item.description ?? '';
      _startAt = item.startAt;
      _endAt = item.endAt;
    } else {
      _startAt = _stopArrival; // handy default; clear it if the time is open
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_startAt != null && _endAt != null && _endAt!.isBefore(_startAt!)) {
      setState(() => _dateError = 'End must be after the start');
      return;
    }

    setState(() => _saving = true);
    final old = _existing;
    final now = DateTime.now();
    final desc = _description.text.trim();

    final item = ItineraryItem(
      id: old?.id ?? const Uuid().v4(),
      stopId: widget.stopId,
      title: _title.text.trim(),
      description: desc.isEmpty ? null : desc,
      startAt: _startAt,
      endAt: _endAt,
      position: old?.position ?? 0,
      createdAt: old?.createdAt ?? now,
      updatedAt: now,
    );

    await ref.read(itineraryProvider(widget.stopId).notifier).save(item);
    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this activity?'),
        content: const Text('Its notes and photos will be removed too.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final notifier = ref.read(itineraryProvider(widget.stopId).notifier);
    context.pop();
    await notifier.delete(widget.itemId!);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit activity' : 'Add activity'),
        actions: [
          if (_isEdit)
            IconButton(
                tooltip: 'Delete',
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline)),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'What are you doing?',
                hintText: 'e.g. Sunset at the fort',
                prefixIcon: Icon(Icons.checklist),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Add a title' : null,
            ),
            const SizedBox(height: 16),
            DateTimeField(
              label: 'Starts',
              value: _startAt,
              initialDate: _stopArrival,
              onCleared: () => setState(() {
                _startAt = null;
                _dateError = null;
              }),
              onChanged: (v) => setState(() {
                _startAt = v;
                _dateError = null;
              }),
            ),
            const SizedBox(height: 16),
            DateTimeField(
              label: 'Ends',
              value: _endAt,
              initialDate: _startAt ?? _stopArrival,
              errorText: _dateError,
              onCleared: () => setState(() {
                _endAt = null;
                _dateError = null;
              }),
              onChanged: (v) => setState(() {
                _endAt = v;
                _dateError = null;
              }),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _description,
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Details (optional)',
                hintText: 'Tickets, meeting point, what to carry...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16)),
              child: Text(_isEdit ? 'Save changes' : 'Add activity'),
            ),
          ],
        ),
      ),
    );
  }
}
