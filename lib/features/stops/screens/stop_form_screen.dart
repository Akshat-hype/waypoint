import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../models/stop.dart';
import '../../../models/transport_mode.dart';
import '../../../providers/repository_providers.dart';
import '../../../providers/stops_provider.dart';
import '../../../providers/trips_provider.dart';
import '../../../shared/widgets/date_time_field.dart';
import '../../../shared/widgets/place_picker.dart';

/// Add a stop (stopId == null) or edit an existing one.
class StopFormScreen extends ConsumerStatefulWidget {
  const StopFormScreen({super.key, required this.tripId, this.stopId});
  final String tripId;
  final String? stopId;

  @override
  ConsumerState<StopFormScreen> createState() => _StopFormScreenState();
}

class _StopFormScreenState extends ConsumerState<StopFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _transportNotes = TextEditingController();
  final _stayName = TextEditingController();
  final _stayUrl = TextEditingController();
  final _stayNotes = TextEditingController();

  DateTime? _arrival;
  DateTime? _departure;
  TransportMode? _mode;
  Stop? _existing;
  String _fromName = '';
  String? _dateError;
  double? _lat;
  double? _lng;
  bool _saving = false;

  bool get _isEdit => widget.stopId != null;

  @override
  void initState() {
    super.initState();
    final trip = ref.read(tripByIdProvider(widget.tripId)).valueOrNull;
    final stops = ref.read(stopsProvider(widget.tripId)).valueOrNull ?? const <Stop>[];

    Stop? prev;
    if (_isEdit) {
      final i = stops.indexWhere((s) => s.id == widget.stopId);
      if (i >= 0) {
        _existing = stops[i];
        prev = i > 0 ? stops[i - 1] : null;
      }
    } else {
      prev = stops.isEmpty ? null : stops.last;
    }
    _fromName = prev?.name ?? trip?.startLocationName ?? 'the start';

    final s = _existing;
    if (s != null) {
      _name.text = s.name;
      _address.text = s.address ?? '';
      _lat = s.lat;
      _lng = s.lng;
      _arrival = s.arrivalAt;
      _departure = s.departureAt;
      _mode = s.transportMode;
      _transportNotes.text = s.transportNotes ?? '';
      _stayName.text = s.accommodationName ?? '';
      _stayUrl.text = s.accommodationUrl ?? '';
      _stayNotes.text = s.accommodationNotes ?? '';
    } else {
      // sensible default: you arrive when you left the previous place
      _arrival = prev?.departureAt ?? prev?.arrivalAt ?? trip?.startAt;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _address, _transportNotes, _stayName, _stayUrl, _stayNotes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPlace() async {
    final p = await showPlacePicker(context, initialQuery: _name.text.trim());
    if (p == null) return;
    setState(() {
      _name.text = p.name;
      _address.text = p.displayName;
      _lat = p.lat;
      _lng = p.lng;
    });
  }

  String? _text(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  String? _normalizedUrl() {
    final t = _stayUrl.text.trim();
    if (t.isEmpty) return null;
    return RegExp(r'^https?://', caseSensitive: false).hasMatch(t) ? t : 'https://$t';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_arrival != null && _departure != null && _departure!.isBefore(_arrival!)) {
      setState(() => _dateError = 'Departure must be after arrival');
      return;
    }

    setState(() => _saving = true);
    final old = _existing;
    final now = DateTime.now();
    final name = _name.text.trim();
    final address = _text(_address);
    final position = old?.position ??
        await ref.read(stopRepositoryProvider).nextPosition(widget.tripId);

    final stop = Stop(
      id: old?.id ?? const Uuid().v4(),
      tripId: widget.tripId,
      position: position,
      name: name,
      address: address,
      lat: _lat,
      lng: _lng,
      arrivalAt: _arrival,
      departureAt: _departure,
      transportMode: _mode,
      transportNotes: _text(_transportNotes),
      accommodationName: _text(_stayName),
      accommodationUrl: _normalizedUrl(),
      accommodationNotes: _text(_stayNotes),
      createdAt: old?.createdAt ?? now,
      updatedAt: now,
    );

    await ref.read(stopsProvider(widget.tripId).notifier).save(stop);
    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this stop?'),
        content: const Text('Its itinerary, notes and photos will be removed too.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final notifier = ref.read(stopsProvider(widget.tripId).notifier);
    context.pop();
    await notifier.delete(widget.stopId!);
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 12),
        child: Text(title,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w700)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit stop' : 'Add stop'),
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _section('Place'),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Stop name',
                hintText: 'e.g. Jaipur',
                prefixIcon: Icon(Icons.place_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Name this stop' : null,
            ),
            const SizedBox(height: 8),
            LocationPickerRow(
              located: _lat != null && _lng != null,
              onPick: _pickPlace,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _address,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Address or area (optional)',
              ),
            ),
            _section('Timing'),
            DateTimeField(
              label: 'Arrive',
              value: _arrival,
              onCleared: () => setState(() {
                _arrival = null;
                _dateError = null;
              }),
              onChanged: (v) => setState(() {
                _arrival = v;
                _dateError = null;
              }),
            ),
            const SizedBox(height: 16),
            DateTimeField(
              label: 'Leave',
              value: _departure,
              initialDate: _arrival,
              errorText: _dateError,
              onCleared: () => setState(() {
                _departure = null;
                _dateError = null;
              }),
              onChanged: (v) => setState(() {
                _departure = v;
                _dateError = null;
              }),
            ),
            _section('Getting here from $_fromName'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in TransportMode.values)
                  ChoiceChip(
                    avatar: Icon(m.icon, size: 18),
                    label: Text(m.label),
                    selected: _mode == m,
                    onSelected: (sel) => setState(() => _mode = sel ? m : null),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _transportNotes,
              decoration: const InputDecoration(
                labelText: 'Transport details (optional)',
                hintText: 'e.g. Train 12956, coach B3',
              ),
            ),
            _section('Accommodation'),
            TextFormField(
              controller: _stayName,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Where are you staying? (optional)',
                prefixIcon: Icon(Icons.bed_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _stayUrl,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Booking link (optional)',
                prefixIcon: Icon(Icons.link),
              ),
              validator: (v) {
                final t = v?.trim() ?? '';
                if (t.isEmpty) return null;
                final u = Uri.tryParse(_normalizedUrl()!);
                return (u == null || !u.host.contains('.')) ? 'Enter a valid link' : null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _stayNotes,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Booking details (optional)',
                hintText: 'Confirmation no., check-in time, address...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16)),
              child: Text(_isEdit ? 'Save changes' : 'Add stop'),
            ),
          ],
        ),
      ),
    );
  }
}
