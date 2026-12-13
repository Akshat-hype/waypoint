class PlaceResult {
  final String name;        // short name, e.g. "Jaipur"
  final String displayName; // full line, e.g. "Jaipur, Rajasthan, India"
  final double lat;
  final double lng;

  const PlaceResult({
    required this.name,
    required this.displayName,
    required this.lat,
    required this.lng,
  });
}

/// UI depends on this interface only, so the provider can be swapped later.
abstract class PlaceSearchService {
  Future<List<PlaceResult>> search(String query);
}
