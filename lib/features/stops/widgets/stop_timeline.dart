import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/link_utils.dart';
import '../../../core/utils/trip_utils.dart';
import '../../../models/stop.dart';
import '../../../models/trip.dart';
import '../../../providers/itinerary_provider.dart';

/// Vertical timeline: trip start -> (transport -> stop)* -> trip end.
class StopTimeline extends StatelessWidget {
  const StopTimeline({
    super.key,
    required this.trip,
    required this.stops,
    required this.onStopTap,
  });

  final Trip trip;
  final List<Stop> stops;
  final void Function(Stop stop) onStopTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final line = scheme.outlineVariant;

    final rows = <Widget>[
      _NodeRow(
        marker: _Marker(color: scheme.primary, child: Icon(Icons.trip_origin, size: 16, color: scheme.onPrimary)),
        lineColor: line,
        child: _PlainNode(
          title: 'Start · ${trip.startLocationName}',
          subtitle: formatDateTime(trip.startAt),
        ),
      ),
    ];

    for (var i = 0; i < stops.length; i++) {
      final s = stops[i];
      rows.add(_ConnectorRow(stop: s, lineColor: line));
      rows.add(_NodeRow(
        marker: _Marker(
          color: scheme.secondary,
          child: Text('${i + 1}',
              style: text.labelMedium?.copyWith(
                  color: scheme.onSecondary, fontWeight: FontWeight.w700)),
        ),
        lineColor: line,
        child: _StopCard(stop: s, onTap: () => onStopTap(s)),
      ));
    }

    rows.add(_NodeRow(
      marker: _Marker(color: scheme.tertiary, child: Icon(Icons.flag, size: 16, color: scheme.onTertiary)),
      lineColor: line,
      showLine: false,
      child: _PlainNode(title: 'Trip ends', subtitle: formatDateTime(trip.endAt)),
    ));

    return Column(children: rows);
  }
}

class _Marker extends StatelessWidget {
  const _Marker({required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: child,
      );
}

class _NodeRow extends StatelessWidget {
  const _NodeRow({
    required this.marker,
    required this.child,
    required this.lineColor,
    this.showLine = true,
  });

  final Widget marker;
  final Widget child;
  final Color lineColor;
  final bool showLine;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 40,
            child: Column(
              children: [
                marker,
                if (showLine)
                  Expanded(
                    child: Center(child: Container(width: 2, color: lineColor)),
                  ),
              ],
            ),
          ),
          Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 4), child: child)),
        ],
      ),
    );
  }
}

class _ConnectorRow extends StatelessWidget {
  const _ConnectorRow({required this.stop, required this.lineColor});
  final Stop stop;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mode = stop.transportMode;
    final notes = stop.transportNotes;
    final label = [if (mode != null) mode.label, if (notes != null) notes].join(' · ');

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 40,
            child: Center(child: Container(width: 2, color: lineColor)),
          ),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 36),
              child: label.isEmpty
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(mode?.icon ?? Icons.route, size: 18, color: scheme.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(label,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(color: scheme.onSurfaceVariant)),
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

class _PlainNode extends StatelessWidget {
  const _PlainNode({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          Text(subtitle, style: text.bodySmall?.copyWith(color: muted)),
        ],
      ),
    );
  }
}

class _StopCard extends ConsumerWidget {
  const _StopCard({required this.stop, required this.onTap});
  final Stop stop;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(itineraryProvider(stop.id)).valueOrNull?.length ?? 0;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;

    final hasStay = stop.accommodationName != null ||
        stop.accommodationUrl != null ||
        stop.accommodationNotes != null;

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
              Text(stop.name,
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              if (stop.address != null)
                Text(stop.address!, style: text.bodySmall?.copyWith(color: muted)),
              if (stop.arrivalAt != null || stop.departureAt != null) ...[
                const SizedBox(height: 8),
                if (stop.arrivalAt != null)
                  _IconLine(Icons.login, 'Arrive · ${formatDateTime(stop.arrivalAt!)}', muted),
                if (stop.departureAt != null)
                  _IconLine(Icons.logout, 'Leave · ${formatDateTime(stop.departureAt!)}', muted),
              ],
              if (count > 0) ...[
                const SizedBox(height: 4),
                _IconLine(Icons.checklist, '$count ${count == 1 ? 'activity' : 'activities'}', muted),
              ],
              if (hasStay) ...[
                const Divider(height: 24),
                if (stop.accommodationName != null)
                  _IconLine(Icons.bed_outlined, stop.accommodationName!, scheme.onSurface),
                if (stop.accommodationNotes != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, left: 24),
                    child: Text(stop.accommodationNotes!,
                        style: text.bodySmall?.copyWith(color: muted)),
                  ),
                if (stop.accommodationUrl != null)
                  Padding(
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
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _IconLine extends StatelessWidget {
  const _IconLine(this.icon, this.text, this.color);
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: color)),
            ),
          ],
        ),
      );
}
