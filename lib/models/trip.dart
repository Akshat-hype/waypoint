class Trip {
  final String id;
  final String ownerId;
  final String title;
  final String? description;
  final String startLocationName;
  final double? startLat;
  final double? startLng;
  final DateTime startAt;
  final DateTime endAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Trip({
    required this.id,
    required this.ownerId,
    required this.title,
    this.description,
    required this.startLocationName,
    this.startLat,
    this.startLng,
    required this.startAt,
    required this.endAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get hasStartCoordinates => startLat != null && startLng != null;

  Trip copyWith({
    String? title,
    String? description,
    String? startLocationName,
    double? startLat,
    double? startLng,
    DateTime? startAt,
    DateTime? endAt,
  }) {
    return Trip(
      id: id,
      ownerId: ownerId,
      title: title ?? this.title,
      description: description ?? this.description,
      startLocationName: startLocationName ?? this.startLocationName,
      startLat: startLat ?? this.startLat,
      startLng: startLng ?? this.startLng,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  factory Trip.fromJson(Map<String, dynamic> j) => Trip(
        id: j['id'] as String,
        ownerId: j['owner_id'] as String,
        title: j['title'] as String,
        description: j['description'] as String?,
        startLocationName: j['start_location_name'] as String,
        startLat: (j['start_lat'] as num?)?.toDouble(),
        startLng: (j['start_lng'] as num?)?.toDouble(),
        startAt: DateTime.parse(j['start_at'] as String),
        endAt: DateTime.parse(j['end_at'] as String),
        createdAt: DateTime.parse(j['created_at'] as String),
        updatedAt: DateTime.parse(j['updated_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'owner_id': ownerId,
        'title': title,
        'description': description,
        'start_location_name': startLocationName,
        'start_lat': startLat,
        'start_lng': startLng,
        'start_at': startAt.toIso8601String(),
        'end_at': endAt.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };
}
