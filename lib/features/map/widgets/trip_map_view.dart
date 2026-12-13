import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../models/stop.dart';
import '../../../models/trip.dart';
import '../../../providers/route_provider.dart';

class _Pin {
  const _Pin(this.point, this.number, this.label, this.stop);
  final LatLng point;
  final int? number; // null = trip start
  final String label;
  final Stop? stop;
}

enum _Tiles { primary, fallback, failed }

const _osmUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const _cartoUrl = 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png';

/// Trip on a real map: start marker, numbered stop markers, route line.
/// Tiles come from OpenStreetMap; if they fail to load we switch to a
/// backup tile server, and show a message if that fails too.
class TripMapView extends ConsumerStatefulWidget {
  const TripMapView({
    super.key,
    required this.trip,
    required this.stops,
    this.interactive = true,
    this.showLabels,
    this.onStopTap,
  });

  final Trip trip;
  final List<Stop> stops;
  final bool interactive;
  final bool? showLabels; // defaults to [interactive]
  final void Function(Stop stop, int number)? onStopTap;

  @override
  ConsumerState<TripMapView> createState() => _TripMapViewState();
}

class _TripMapViewState extends ConsumerState<TripMapView> {
  _Tiles _tiles = _Tiles.primary;
  bool _errorQueued = false;
  DateTime _ignoreErrorsUntil = DateTime.fromMillisecondsSinceEpoch(0);

  void _onTileError(dynamic tile, Object error, StackTrace? stack) {
    if (_errorQueued || DateTime.now().isBefore(_ignoreErrorsUntil)) return;
    _errorQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _errorQueued = false;
      if (!mounted) return;
      setState(() {
        if (_tiles == _Tiles.primary) {
          _tiles = _Tiles.fallback;
          // ignore late errors from the tiles we just gave up on
          _ignoreErrorsUntil = DateTime.now().add(const Duration(seconds: 5));
        } else {
          _tiles = _Tiles.failed;
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final trip = widget.trip;
    final stops = widget.stops;
    final labels = widget.showLabels ?? widget.interactive;

    final pins = <_Pin>[
      if (trip.hasStartCoordinates)
        _Pin(LatLng(trip.startLat!, trip.startLng!), null, trip.startLocationName, null),
      for (var i = 0; i < stops.length; i++)
        if (stops[i].hasCoordinates)
          _Pin(LatLng(stops[i].lat!, stops[i].lng!), i + 1, stops[i].name, stops[i]),
    ];

    if (pins.isEmpty) return const _EmptyMap();

    final points = pins.map((p) => p.point).toList();
    final signature = points.map((p) => '${p.latitude},${p.longitude}').join('|');
    final fallback = _tiles != _Tiles.primary;

    // Road routes arrive a moment after the map; until then (or for legs that
    // can't follow roads) a straight line is drawn.
    final routes = ref.watch(tripRoutesProvider(trip.id)).valueOrNull ??
        const <String, List<LatLng>>{};
    final polylines = [
      for (final plan in planLegs(trip, stops))
        _legLine(plan, routes[plan.key], scheme),
    ];

    return FlutterMap(
      // new key => map re-fits whenever the pinned places change
      key: ValueKey(signature),
      options: MapOptions(
        initialCenter: points.first,
        initialZoom: 12,
        initialCameraFit: points.length >= 2
            ? CameraFit.bounds(
                bounds: LatLngBounds.fromPoints(points),
                padding: labels
                    ? const EdgeInsets.fromLTRB(56, 72, 56, 88)
                    : const EdgeInsets.all(48),
                maxZoom: 15,
              )
            : null,
        interactionOptions: InteractionOptions(
          flags: widget.interactive
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
      ),
      children: [
        TileLayer(
          key: ValueKey(fallback),
          urlTemplate: fallback ? _cartoUrl : _osmUrl,
          subdomains: fallback ? const ['a', 'b', 'c', 'd'] : const ['a', 'b', 'c'],
          userAgentPackageName: 'com.boardigital.waypoint',
          errorTileCallback: _onTileError,
        ),
        if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
        MarkerLayer(
          markers: [
            for (final p in pins)
              Marker(
                point: p.point,
                width: labels ? 120 : 36,
                height: labels ? 76 : 36,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: (p.stop == null || widget.onStopTap == null)
                      ? null
                      : () => widget.onStopTap!(p.stop!, p.number!),
                  child: labels
                      ? Column(
                          children: [
                            const SizedBox(height: 22),
                            SizedBox(
                                width: 32,
                                height: 32,
                                child: _PinCircle(number: p.number)),
                            const SizedBox(height: 2),
                            _PinLabel(p.label),
                          ],
                        )
                      : _PinCircle(number: p.number),
                ),
              ),
          ],
        ),
        if (_tiles == _Tiles.failed)
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Material(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Text(
                    "Map tiles couldn't load. Check your internet connection.",
                    style: TextStyle(color: scheme.onErrorContainer, fontSize: 12),
                  ),
                ),
              ),
            ),
          ),
        RichAttributionWidget(
          attributions: [
            TextSourceAttribution(
              fallback ? 'OpenStreetMap contributors © CARTO' : 'OpenStreetMap contributors',
              onTap: () => launchUrl(
                Uri.parse('https://www.openstreetmap.org/copyright'),
                mode: LaunchMode.externalApplication,
              ),
            ),
            TextSourceAttribution('Routes: FOSSGIS OSRM'),
          ],
        ),
      ],
    );
  }
}

class _PinCircle extends StatelessWidget {
  const _PinCircle({required this.number});
  final int? number;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isStart = number == null;
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isStart ? scheme.primary : scheme.secondary,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black38)],
      ),
      child: isStart
          ? Icon(Icons.trip_origin, size: 18, color: scheme.onPrimary)
          : Text('$number',
              style: TextStyle(
                  color: scheme.onSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 14)),
    );
  }
}

class _PinLabel extends StatelessWidget {
  const _PinLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(maxWidth: 112),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [BoxShadow(blurRadius: 3, color: Colors.black26)],
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w600, color: scheme.onSurface),
      ),
    );
  }
}

class _EmptyMap extends StatelessWidget {
  const _EmptyMap();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.surfaceContainerHighest,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.map_outlined, size: 40, color: scheme.primary),
          const SizedBox(height: 8),
          Text('Nothing pinned yet', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            'Places are pinned automatically from their names. You can also tap "Find on map" when editing.',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Road route = solid line along the roads. Train, flight, ferry and other
/// legs = thinner straight line in a different colour. A road leg still
/// loading (or that failed) = faded straight line.
Polyline _legLine(LegPlan plan, List<LatLng>? route, ColorScheme scheme) {
  if (route != null) {
    return Polyline(
      points: route,
      strokeWidth: 5,
      color: scheme.primary,
      borderStrokeWidth: 2,
      borderColor: Colors.white,
    );
  }
  final straight = [plan.from, plan.to];
  if (plan.profile == null) {
    return Polyline(
      points: straight,
      strokeWidth: 3,
      color: scheme.tertiary,
      borderStrokeWidth: 1.5,
      borderColor: Colors.white,
    );
  }
  return Polyline(
    points: straight,
    strokeWidth: 3,
    color: scheme.primary.withValues(alpha: 0.45),
  );
}
