import '../models/app_user.dart';
import '../models/itinerary_item.dart';
import '../models/note.dart';
import '../models/photo.dart';
import '../models/stop.dart';
import '../models/trip.dart';
import '../models/trip_member.dart';

/// The UI only talks to these interfaces. Today they are backed by SQLite;
/// later, an API-backed implementation can be swapped in.

abstract class TripRepository {
  Future<List<Trip>> getAll();
  Future<Trip?> getById(String id);
  Future<void> save(Trip trip); // insert or update
  Future<void> delete(String id); // cascades to stops, notes, photos, members
}

abstract class StopRepository {
  Future<List<Stop>> getByTrip(String tripId); // ordered by position
  Future<int> nextPosition(String tripId);
  Future<void> save(Stop stop);
  Future<void> delete(String id); // renumbers remaining stops
  Future<void> reorder(String tripId, List<String> orderedStopIds);
}

abstract class ItineraryRepository {
  Future<List<ItineraryItem>> getByStop(String stopId);
  Future<void> save(ItineraryItem item);
  Future<void> delete(String id);
}

abstract class NoteRepository {
  Future<List<Note>> getByStop(String stopId);
  Future<List<Note>> getByItem(String itineraryItemId);
  Future<void> save(Note note);
  Future<void> delete(String id);
}

abstract class PhotoRepository {
  Future<List<Photo>> getByStop(String stopId);
  Future<List<Photo>> getByItem(String itineraryItemId);
  Future<void> save(Photo photo);
  Future<void> delete(String id);
}

abstract class MemberRepository {
  Future<List<TripMember>> getByTrip(String tripId);
  Future<void> save(TripMember member);
  Future<void> remove(String tripId, String userId);
}

abstract class UserRepository {
  Future<AppUser?> getById(String id);
  Future<AppUser?> getByEmail(String email);
  Future<void> save(AppUser user);
}
