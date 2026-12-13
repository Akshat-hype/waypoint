import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/local_user.dart';
import '../../../core/routing/app_router.dart';
import '../../../models/trip.dart';
import '../../../providers/trips_provider.dart';
import '../../../shared/widgets/date_time_field.dart';
import '../../../shared/widgets/place_picker.dart';

/// Create a trip (tripId == null) or edit an existing one.
class TripFormScreen extends ConsumerStatefulWidget {
  const TripFormScreen({super.key, this.tripId});
  final String? tripId;

  @override
  ConsumerState<TripFormScreen> createState() => _TripFormScreenState();
}

class _TripFormScreenState extends ConsumerState<TripFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _startLocation = TextEditingController();

  late DateTime _startAt;
  late DateTime _endAt;
  Trip? _existing;
  String? _dateError;
  double? _lat;
  double? _lng;
  bool _saving = false;

  bool get _isEdit => widget.tripId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _existing = ref
          .read(tripsProvider)
          .valueOrNull
          ?.where((t) => t.id == widget.tripId)
          .firstOrNull;
    }

    final t = _existing;
    if (t != null) {
      _title.text = t.title;
      _description.text = t.description ?? '';
      _startLocation.text = t.startLocationName;
      _lat = t.startLat;
      _lng = t.startLng;
      _startAt = t.startAt;
      _endAt = t.endAt;
    } else {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      _startAt = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 9);
      _endAt = _startAt.add(const Duration(days: 3));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _startLocation.dispose();
    super.dispose();
  }

  Future<void> _pickPlace() async {
    final p = await showPlacePicker(context, initialQuery: _startLocation.text.trim());
    if (p == null) return;
    setState(() {
      _startLocation.text = p.name;
      _lat = p.lat;
      _lng = p.lng;
    });
  }

  void _onStartChanged(DateTime v) {
    setState(() {
      _startAt = v;
      if (_endAt.isBefore(v)) _endAt = v.add(const Duration(days: 1));
      _dateError = null;
    });
  }

  void _onEndChanged(DateTime v) {
    setState(() {
      _endAt = v;
      _dateError = null;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_endAt.isBefore(_startAt)) {
      setState(() => _dateError = 'End must be after the start');
      return;
    }

    setState(() => _saving = true);
    final now = DateTime.now();
    final old = _existing;
    final locationName = _startLocation.text.trim();
    final desc = _description.text.trim();

    final trip = Trip(
      id: old?.id ?? const Uuid().v4(),
      ownerId: old?.ownerId ?? localUserId,
      title: _title.text.trim(),
      description: desc.isEmpty ? null : desc,
      startLocationName: locationName,
      startLat: _lat,
      startLng: _lng,
      startAt: _startAt,
      endAt: _endAt,
      createdAt: old?.createdAt ?? now,
      updatedAt: now,
    );

    await ref.read(tripsProvider.notifier).save(trip);
    if (!mounted) return;

    if (_isEdit) {
      context.pop();
    } else {
      context.pushReplacement(Routes.trip(trip.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit trip' : 'New trip')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Trip name',
                hintText: 'e.g. Rajasthan road trip',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Give your trip a name' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _startLocation,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Starting from',
                hintText: 'City or place',
                prefixIcon: Icon(Icons.trip_origin),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Where does the trip start?'
                  : null,
            ),
            const SizedBox(height: 8),
            LocationPickerRow(
              located: _lat != null && _lng != null,
              onPick: _pickPlace,
            ),
            const SizedBox(height: 16),
            DateTimeField(
              label: 'Starts',
              value: _startAt,
              onChanged: _onStartChanged,
            ),
            const SizedBox(height: 16),
            DateTimeField(
              label: 'Ends',
              value: _endAt,
              onChanged: _onEndChanged,
              errorText: _dateError,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _description,
              minLines: 3,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16)),
              child: Text(_isEdit ? 'Save changes' : 'Create trip'),
            ),
          ],
        ),
      ),
    );
  }
}
