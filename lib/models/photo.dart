/// A photo attached to exactly one of: a stop OR an itinerary item.
/// [url] is a local file path for now, and a remote URL once the backend exists.
class Photo {
  final String id;
  final String tripId;
  final String? stopId;
  final String? itineraryItemId;
  final String uploaderId;
  final String url;
  final String? caption;
  final DateTime createdAt;

  const Photo({
    required this.id,
    required this.tripId,
    this.stopId,
    this.itineraryItemId,
    required this.uploaderId,
    required this.url,
    this.caption,
    required this.createdAt,
  }) : assert((stopId == null) != (itineraryItemId == null),
            'A photo must belong to exactly one of stop or itinerary item');

  factory Photo.fromJson(Map<String, dynamic> j) => Photo(
        id: j['id'] as String,
        tripId: j['trip_id'] as String,
        stopId: j['stop_id'] as String?,
        itineraryItemId: j['itinerary_item_id'] as String?,
        uploaderId: j['uploader_id'] as String,
        url: j['url'] as String,
        caption: j['caption'] as String?,
        createdAt: DateTime.parse(j['created_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'trip_id': tripId,
        'stop_id': stopId,
        'itinerary_item_id': itineraryItemId,
        'uploader_id': uploaderId,
        'url': url,
        'caption': caption,
        'created_at': createdAt.toIso8601String(),
      };
}
