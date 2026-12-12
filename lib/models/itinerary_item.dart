DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);

class ItineraryItem {
  final String id;
  final String stopId;
  final String title;
  final String? description;
  final DateTime? startAt;
  final DateTime? endAt;
  final int position;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ItineraryItem({
    required this.id,
    required this.stopId,
    required this.title,
    this.description,
    this.startAt,
    this.endAt,
    this.position = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  ItineraryItem copyWith({
    String? title,
    String? description,
    DateTime? startAt,
    DateTime? endAt,
    int? position,
  }) {
    return ItineraryItem(
      id: id,
      stopId: stopId,
      title: title ?? this.title,
      description: description ?? this.description,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      position: position ?? this.position,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  factory ItineraryItem.fromJson(Map<String, dynamic> j) => ItineraryItem(
        id: j['id'] as String,
        stopId: j['stop_id'] as String,
        title: j['title'] as String,
        description: j['description'] as String?,
        startAt: _date(j['start_at']),
        endAt: _date(j['end_at']),
        position: (j['position'] as int?) ?? 0,
        createdAt: DateTime.parse(j['created_at'] as String),
        updatedAt: DateTime.parse(j['updated_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'stop_id': stopId,
        'title': title,
        'description': description,
        'start_at': startAt?.toIso8601String(),
        'end_at': endAt?.toIso8601String(),
        'position': position,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };
}
