import 'package:go_router/go_router.dart';

import '../../features/map/screens/trip_map_screen.dart';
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
  static String editStop(String tripId, String stopId) =>
      '/trips/$tripId/stops/$stopId/edit';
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
            // 'stops/new' must stay above 'stops/:stopId/edit'
            GoRoute(
              path: 'stops/new',
              builder: (context, state) =>
                  StopFormScreen(tripId: state.pathParameters['id']!),
            ),
            GoRoute(
              path: 'stops/:stopId/edit',
              builder: (context, state) => StopFormScreen(
                tripId: state.pathParameters['id']!,
                stopId: state.pathParameters['stopId'],
              ),
            ),
          ],
        ),
      ],
    ),
  ],
);
