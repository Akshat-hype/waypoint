import 'package:flutter/material.dart';

import '../../core/utils/trip_utils.dart';

/// Tap to pick a date, then a time. Reused for trips, stops and itinerary.
/// Pass [onCleared] to make an optional field that can be emptied.
class DateTimeField extends StatelessWidget {
  const DateTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.onCleared,
    this.initialDate,
    this.errorText,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final VoidCallback? onCleared;
  final DateTime? initialDate; // used when value is empty
  final String? errorText;

  Future<void> _pick(BuildContext context) async {
    final base = value ?? initialDate ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !context.mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    final t = time ?? TimeOfDay.fromDateTime(base);
    onChanged(DateTime(date.year, date.month, date.day, t.hour, t.minute));
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final canClear = value != null && onCleared != null;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _pick(context),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          errorText: errorText,
          suffixIcon: canClear
              ? IconButton(
                  tooltip: 'Clear',
                  icon: const Icon(Icons.close),
                  onPressed: onCleared,
                )
              : const Icon(Icons.event),
        ),
        child: value == null
            ? Text('Not set', style: TextStyle(color: muted))
            : Text(formatDateTime(value!)),
      ),
    );
  }
}
