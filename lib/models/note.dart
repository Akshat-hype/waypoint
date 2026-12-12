/// A note attached to exactly one of: a stop OR an itinerary item.
class Note {
  final String id;
  final String tripId;
  final String? stopId;
  final String? itineraryItemId;
  final String authorId;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Note({
    required this.id,
    required this.tripId,
    this.stopId,
    this.itineraryItemId,
    required this.authorId,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
  }) : assert((stopId == null) != (itineraryItemId == null),
            'A note must belong to exactly one of stop or itinerary item');

  Note copyWith({String? content}) => Note(
        id: id,
        tripId: tripId,
        stopId: stopId,
        itineraryItemId: itineraryItemId,
        authorId: authorId,
        content: content ?? this.content,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );

  factory Note.fromJson(Map<String, dynamic> j) => Note(
        id: j['id'] as String,
        tripId: j['trip_id'] as String,
        stopId: j['stop_id'] as String?,
        itineraryItemId: j['itinerary_item_id'] as String?,
        authorId: j['author_id'] as String,
        content: j['content'] as String,
        createdAt: DateTime.parse(j['created_at'] as String),
        updatedAt: DateTime.parse(j['updated_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'trip_id': tripId,
        'stop_id': stopId,
        'itinerary_item_id': itineraryItemId,
        'author_id': authorId,
        'content': content,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };
}
