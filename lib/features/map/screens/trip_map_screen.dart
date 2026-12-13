import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/utils/link_utils.dart';
import '../../../core/utils/trip_utils.dart';
import '../../../models/stop.dart';
import '../../../models/trip.dart';
import '../../../providers/auto_pin_provider.dart';
import '../../../providers/stops_provider.dart';
import '../../../providers/trips_provider.dart';
import '../widgets/trip_map_view.dart';

class TripMapScreen extends ConsumerWidget {
  const TripMapScreen({super.key, required this.tripId});
  final String tripId;

  void _showStop(BuildContext context, Trip trip, Stop stop, int number) {
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final transport = [
      if (stop.transportMode != null) stop.transportMode!.label,
      if (stop.transportNotes != null) stop.transportNotes!,
    ].join(' · ');

    Widget line(IconData icon, String value) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: muted),
              const SizedBox(width: 10),
              Expanded(child: Text(value, style: text.bodyMedium)),
            ],
          ),
        );

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$number · ${stop.name}',
                  style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              if (stop.address != null)
                Text(stop.address!, style: text.bodySmall?.copyWith(color: muted)),
              const SizedBox(height: 8),
              if (transport.isNotEmpty)
                line(stop.transportMode?.icon ?? Icons.route, transport),
              if (stop.arrivalAt != null)
                line(Icons.login, 'Arrive · ${formatDateTime(stop.arrivalAt!)}'),
              if (stop.departureAt != null)
                line(Icons.logout, 'Leave · ${formatDateTime(stop.departureAt!)}'),
              if (stop.accommodationName != null)
                line(Icons.bed_outlined, stop.accommodationName!),
              const SizedBox(height: 16),
              Row(
                children: [
                  FilledButton.tonal(
                    onPressed: () {
                      Navigator.pop(ctx);
                      context.push(Routes.editStop(trip.id, stop.id));
                    },
                    child: const Text('Edit stop'),
                  ),
                  if (stop.accommodationUrl != null) ...[
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: () => openLink(context, stop.accommodationUrl!),
                      child: const Text('Booking link'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(autoPinProvider(tripId));
    final trip = ref.watch(tripByIdProvider(tripId)).valueOrNull;
    final stops = ref.watch(stopsProvider(tripId)).valueOrNull ?? const <Stop>[];

    if (trip == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Trip not found')));
    }

    final missing = stops.where((s) => !s.hasCoordinates).length;

    return Scaffold(
      appBar: AppBar(title: Text(trip.title)),
      body: Stack(
        children: [
          Positioned.fill(
            child: TripMapView(
              trip: trip,
              stops: stops,
              onStopTap: (stop, number) => _showStop(context, trip, stop, number),
            ),
          ),
          if (missing > 0)
            Positioned(
              left: 12,
              right: 12,
              bottom: 12 + MediaQuery.paddingOf(context).bottom,
              child: Card(
                color: Theme.of(context).colorScheme.surface,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          missing == 1
                              ? '1 stop isn\'t pinned yet. Edit it and tap "Find on map".'
                              : '$missing stops aren\'t pinned yet. Edit them and tap "Find on map".',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
