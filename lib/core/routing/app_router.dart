import 'package:go_router/go_router.dart';

import '../../features/itinerary/screens/itinerary_item_detail_screen.dart';
import '../../features/itinerary/screens/itinerary_item_form_screen.dart';
import '../../features/map/screens/trip_map_screen.dart';
import '../../features/stops/screens/stop_detail_screen.dart';
import '../../features/stops/screens/stop_form_screen.dart';
import '../../features/trips/screens/trip_detail_screen.dart';
import '../../features/trips/screens/trip_form_screen.dart';
import '../../features/trips/screens/trips_screen.dart';

class Routes {
  Routes._();
  static const trips = '/';
  static const newTrip = '/trips/new';
  static String trip(String id) => '/trips/$id';
  static String editTrip(String id) => '/trips/$id/edit';
  static String tripMap(String id) => '/trips/$id/map';
  static String newStop(String tripId) => '/trips/$tripId/stops/new';
  static String stop(String tripId, String stopId) => '/trips/$tripId/stops/$stopId';
  static String editStop(String tripId, String stopId) =>
      '/trips/$tripId/stops/$stopId/edit';
  static String newItem(String tripId, String stopId) =>
      '/trips/$tripId/stops/$stopId/items/new';
  static String item(String tripId, String stopId, String itemId) =>
      '/trips/$tripId/stops/$stopId/items/$itemId';
  static String editItem(String tripId, String stopId, String itemId) =>
      '/trips/$tripId/stops/$stopId/items/$itemId/edit';
}

final appRouter = GoRouter(
  initialLocation: Routes.trips,
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const TripsScreen(),
      routes: [
        // 'trips/new' must stay above 'trips/:id'
        GoRoute(
          path: 'trips/new',
          builder: (context, state) => const TripFormScreen(),
        ),
        GoRoute(
          path: 'trips/:id',
          builder: (context, state) =>
              TripDetailScreen(tripId: state.pathParameters['id']!),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (context, state) =>
                  TripFormScreen(tripId: state.pathParameters['id']),
            ),
            GoRoute(
              path: 'map',
              builder: (context, state) =>
                  TripMapScreen(tripId: state.pathParameters['id']!),
            ),
            // 'stops/new' must stay above 'stops/:stopId'
            GoRoute(
              path: 'stops/new',
              builder: (context, state) =>
                  StopFormScreen(tripId: state.pathParameters['id']!),
            ),
            GoRoute(
              path: 'stops/:stopId',
              builder: (context, state) => StopDetailScreen(
                tripId: state.pathParameters['id']!,
                stopId: state.pathParameters['stopId']!,
              ),
              routes: [
                GoRoute(
                  path: 'edit',
                  builder: (context, state) => StopFormScreen(
                    tripId: state.pathParameters['id']!,
                    stopId: state.pathParameters['stopId'],
                  ),
                ),
                // 'items/new' must stay above 'items/:itemId/edit'
                GoRoute(
                  path: 'items/new',
                  builder: (context, state) => ItineraryItemFormScreen(
                    tripId: state.pathParameters['id']!,
                    stopId: state.pathParameters['stopId']!,
                  ),
                ),
                GoRoute(
                  path: 'items/:itemId',
                  builder: (context, state) => ItineraryItemDetailScreen(
                    tripId: state.pathParameters['id']!,
                    stopId: state.pathParameters['stopId']!,
                    itemId: state.pathParameters['itemId']!,
                  ),
                  routes: [
                    GoRoute(
                      path: 'edit',
                      builder: (context, state) => ItineraryItemFormScreen(
                        tripId: state.pathParameters['id']!,
                        stopId: state.pathParameters['stopId']!,
                        itemId: state.pathParameters['itemId'],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);
