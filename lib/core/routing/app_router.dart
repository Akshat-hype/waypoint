import 'package:go_router/go_router.dart';

import '../../features/trips/screens/trips_screen.dart';

class Routes {
  Routes._();
  static const trips = '/';
}

final appRouter = GoRouter(
  initialLocation: Routes.trips,
  routes: [
    GoRoute(
      path: Routes.trips,
      builder: (context, state) => const TripsScreen(),
    ),
  ],
);
