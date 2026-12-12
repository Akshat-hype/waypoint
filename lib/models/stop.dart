import 'transport_mode.dart';

DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);

class Stop {
  final String id;
  final String tripId;
  final int position;
  final String name;
  final String? address;
  final double? lat;
  final double? lng;
  final DateTime? arrivalAt;
  final DateTime? departureAt;

  /// How you travel TO this stop from the previous stop (or trip start).
  final TransportMode? transportMode;
  final String? transportNotes;

  final String? accommodationName;
  final String? accommodationUrl;
  final String? accommodationNotes;

  final DateTime createdAt;
  final DateTime updatedAt;

  const Stop({
    required this.id,
    required this.tripId,
    required this.position,
    required this.name,
    this.address,
    this.lat,
    this.lng,
    this.arrivalAt,
    this.departureAt,
    this.transportMode,
    this.transportNotes,
    this.accommodationName,
    this.accommodationUrl,
    this.accommodationNotes,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get hasCoordinates => lat != null && lng != null;

  Stop copyWith({
    int? position,
    String? name,
    String? address,
    double? lat,
    double? lng,
    DateTime? arrivalAt,
    DateTime? departureAt,
    TransportMode? transportMode,
    String? transportNotes,
    String? accommodationName,
    String? accommodationUrl,
    String? accommodationNotes,
  }) {
    return Stop(
      id: id,
      tripId: tripId,
      position: position ?? this.position,
      name: name ?? this.name,
      address: address ?? this.address,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      arrivalAt: arrivalAt ?? this.arrivalAt,
      departureAt: departureAt ?? this.departureAt,
      transportMode: transportMode ?? this.transportMode,
      transportNotes: transportNotes ?? this.transportNotes,
      accommodationName: accommodationName ?? this.accommodationName,
      accommodationUrl: accommodationUrl ?? this.accommodationUrl,
      accommodationNotes: accommodationNotes ?? this.accommodationNotes,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  factory Stop.fromJson(Map<String, dynamic> j) => Stop(
        id: j['id'] as String,
        tripId: j['trip_id'] as String,
        position: j['position'] as int,
        name: j['name'] as String,
        address: j['address'] as String?,
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
        arrivalAt: _date(j['arrival_at']),
        departureAt: _date(j['departure_at']),
        transportMode: j['transport_mode'] == null
            ? null
            : TransportMode.values.byName(j['transport_mode'] as String),
        transportNotes: j['transport_notes'] as String?,
        accommodationName: j['accommodation_name'] as String?,
        accommodationUrl: j['accommodation_url'] as String?,
        accommodationNotes: j['accommodation_notes'] as String?,
        createdAt: DateTime.parse(j['created_at'] as String),
        updatedAt: DateTime.parse(j['updated_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'trip_id': tripId,
        'position': position,
        'name': name,
        'address': address,
        'lat': lat,
        'lng': lng,
        'arrival_at': arrivalAt?.toIso8601String(),
        'departure_at': departureAt?.toIso8601String(),
        'transport_mode': transportMode?.name,
        'transport_notes': transportNotes,
        'accommodation_name': accommodationName,
        'accommodation_url': accommodationUrl,
        'accommodation_notes': accommodationNotes,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };
}
