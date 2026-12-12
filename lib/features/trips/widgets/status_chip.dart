import 'package:flutter/material.dart';

import '../../../core/utils/trip_utils.dart';

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final TripStatus status;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final (label, bg, fg) = switch (status) {
      TripStatus.upcoming => ('Upcoming', s.primaryContainer, s.onPrimaryContainer),
      TripStatus.ongoing => ('Ongoing', s.tertiaryContainer, s.onTertiaryContainer),
      TripStatus.completed => ('Completed', s.surfaceContainerHighest, s.onSurfaceVariant),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label,
          style: Theme.of(context)
              .textTheme
              .labelMedium
              ?.copyWith(color: fg, fontWeight: FontWeight.w600)),
    );
  }
}
