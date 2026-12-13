import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/nominatim_service.dart';
import '../services/place_search_service.dart';

final placeSearchServiceProvider =
    Provider<PlaceSearchService>((ref) => NominatimService());
