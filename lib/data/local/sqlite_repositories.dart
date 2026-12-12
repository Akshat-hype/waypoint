import 'package:sqflite/sqflite.dart';

import '../../models/app_user.dart';
import '../../models/itinerary_item.dart';
import '../../models/note.dart';
import '../../models/photo.dart';
import '../../models/stop.dart';
import '../../models/trip.dart';
import '../../models/trip_member.dart';
import '../../repositories/repositories.dart';
import 'db_helpers.dart';

class SqliteTripRepository implements TripRepository {
  SqliteTripRepository(this._db);
  final Database _db;

  @override
  Future<List<Trip>> getAll() async {
    final rows = await _db.query('trips', orderBy: 'start_at DESC');
    return rows.map(Trip.fromJson).toList();
  }

  @override
  Future<Trip?> getById(String id) async {
    final rows = await _db.query('trips', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Trip.fromJson(rows.first);
  }

  @override
  Future<void> save(Trip trip) =>
      upsert(_db, 'trips', trip.toJson(), where: 'id = ?', whereArgs: [trip.id]);

  @override
  Future<void> delete(String id) =>
      _db.delete('trips', where: 'id = ?', whereArgs: [id]);
}

class SqliteStopRepository implements StopRepository {
  SqliteStopRepository(this._db);
  final Database _db;

  @override
  Future<List<Stop>> getByTrip(String tripId) async {
    final rows = await _db.query('stops',
        where: 'trip_id = ?', whereArgs: [tripId], orderBy: 'position ASC');
    return rows.map(Stop.fromJson).toList();
  }

  @override
  Future<int> nextPosition(String tripId) async {
    final r = await _db.rawQuery(
        'SELECT COALESCE(MAX(position), 0) + 1 AS next FROM stops WHERE trip_id = ?',
        [tripId]);
    return r.first['next'] as int;
  }

  @override
  Future<void> save(Stop stop) =>
      upsert(_db, 'stops', stop.toJson(), where: 'id = ?', whereArgs: [stop.id]);

  @override
  Future<void> delete(String id) => _db.transaction((txn) async {
        final rows = await txn.query('stops',
            columns: ['trip_id'], where: 'id = ?', whereArgs: [id]);
        if (rows.isEmpty) return;
        final tripId = rows.first['trip_id'] as String;

        await txn.delete('stops', where: 'id = ?', whereArgs: [id]);

        // close the gap in positions
        final remaining = await txn.query('stops',
            columns: ['id'],
            where: 'trip_id = ?',
            whereArgs: [tripId],
            orderBy: 'position ASC');
        for (var i = 0; i < remaining.length; i++) {
          await txn.update('stops', {'position': i + 1},
              where: 'id = ?', whereArgs: [remaining[i]['id']]);
        }
      });

  @override
  Future<void> reorder(String tripId, List<String> orderedStopIds) =>
      _db.transaction((txn) async {
        for (var i = 0; i < orderedStopIds.length; i++) {
          await txn.update(
            'stops',
            {'position': i + 1, 'updated_at': DateTime.now().toIso8601String()},
            where: 'id = ? AND trip_id = ?',
            whereArgs: [orderedStopIds[i], tripId],
          );
        }
      });
}

class SqliteItineraryRepository implements ItineraryRepository {
  SqliteItineraryRepository(this._db);
  final Database _db;

  @override
  Future<List<ItineraryItem>> getByStop(String stopId) async {
    final rows = await _db.query('itinerary_items',
        where: 'stop_id = ?',
        whereArgs: [stopId],
        orderBy: 'position ASC, start_at ASC');
    return rows.map(ItineraryItem.fromJson).toList();
  }

  @override
  Future<void> save(ItineraryItem item) => upsert(
      _db, 'itinerary_items', item.toJson(),
      where: 'id = ?', whereArgs: [item.id]);

  @override
  Future<void> delete(String id) =>
      _db.delete('itinerary_items', where: 'id = ?', whereArgs: [id]);
}

class SqliteNoteRepository implements NoteRepository {
  SqliteNoteRepository(this._db);
  final Database _db;

  Future<List<Note>> _query(String column, String id) async {
    final rows = await _db.query('notes',
        where: '$column = ?', whereArgs: [id], orderBy: 'created_at ASC');
    return rows.map(Note.fromJson).toList();
  }

  @override
  Future<List<Note>> getByStop(String stopId) => _query('stop_id', stopId);

  @override
  Future<List<Note>> getByItem(String itineraryItemId) =>
      _query('itinerary_item_id', itineraryItemId);

  @override
  Future<void> save(Note note) =>
      upsert(_db, 'notes', note.toJson(), where: 'id = ?', whereArgs: [note.id]);

  @override
  Future<void> delete(String id) =>
      _db.delete('notes', where: 'id = ?', whereArgs: [id]);
}

class SqlitePhotoRepository implements PhotoRepository {
  SqlitePhotoRepository(this._db);
  final Database _db;

  Future<List<Photo>> _query(String column, String id) async {
    final rows = await _db.query('photos',
        where: '$column = ?', whereArgs: [id], orderBy: 'created_at ASC');
    return rows.map(Photo.fromJson).toList();
  }

  @override
  Future<List<Photo>> getByStop(String stopId) => _query('stop_id', stopId);

  @override
  Future<List<Photo>> getByItem(String itineraryItemId) =>
      _query('itinerary_item_id', itineraryItemId);

  @override
  Future<void> save(Photo photo) => upsert(_db, 'photos', photo.toJson(),
      where: 'id = ?', whereArgs: [photo.id]);

  @override
  Future<void> delete(String id) =>
      _db.delete('photos', where: 'id = ?', whereArgs: [id]);
}

class SqliteMemberRepository implements MemberRepository {
  SqliteMemberRepository(this._db);
  final Database _db;

  @override
  Future<List<TripMember>> getByTrip(String tripId) async {
    final rows = await _db.query('trip_members',
        where: 'trip_id = ?', whereArgs: [tripId], orderBy: 'invited_at ASC');
    return rows.map(TripMember.fromJson).toList();
  }

  @override
  Future<void> save(TripMember m) => upsert(_db, 'trip_members', m.toJson(),
      where: 'trip_id = ? AND user_id = ?', whereArgs: [m.tripId, m.userId]);

  @override
  Future<void> remove(String tripId, String userId) => _db.delete(
      'trip_members',
      where: 'trip_id = ? AND user_id = ?',
      whereArgs: [tripId, userId]);
}

class SqliteUserRepository implements UserRepository {
  SqliteUserRepository(this._db);
  final Database _db;

  @override
  Future<AppUser?> getById(String id) async {
    final rows = await _db.query('users', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : AppUser.fromJson(rows.first);
  }

  @override
  Future<AppUser?> getByEmail(String email) async {
    final rows = await _db.query('users',
        where: 'LOWER(email) = ?', whereArgs: [email.toLowerCase()]);
    return rows.isEmpty ? null : AppUser.fromJson(rows.first);
  }

  @override
  Future<void> save(AppUser user) => upsert(_db, 'users', user.toJson(),
      where: 'id = ?', whereArgs: [user.id]);
}
