import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/local_user.dart';

/// Local SQLite database. Tables mirror schema.sql (Postgres) so the
/// backend can replace this layer later without touching the UI.
class AppDatabase {
  AppDatabase._();

  static const _fileName = 'waypoint.db';
  static const _version = 1;

  static Future<Database> open() async {
    final path = join(await getDatabasesPath(), _fileName);
    final db = await openDatabase(
      path,
      version: _version,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
    );

    // Make sure the single local user exists.
    await db.insert(
      'users',
      {'id': localUserId, 'name': localUserName, 'email': localUserEmail},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    return db;
  }

  static Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();

    batch.execute('''
      CREATE TABLE users (
        id         TEXT PRIMARY KEY,
        name       TEXT NOT NULL,
        email      TEXT NOT NULL UNIQUE,
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
      )''');

    batch.execute('''
      CREATE TABLE trips (
        id                  TEXT PRIMARY KEY,
        owner_id            TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        title               TEXT NOT NULL,
        description         TEXT,
        start_location_name TEXT NOT NULL,
        start_lat           REAL,
        start_lng           REAL,
        start_at            TEXT NOT NULL,
        end_at              TEXT NOT NULL,
        created_at          TEXT NOT NULL,
        updated_at          TEXT NOT NULL
      )''');
    batch.execute('CREATE INDEX idx_trips_owner ON trips(owner_id)');

    batch.execute('''
      CREATE TABLE trip_members (
        trip_id    TEXT NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
        user_id    TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        role       TEXT NOT NULL DEFAULT 'editor',
        status     TEXT NOT NULL DEFAULT 'pending',
        invited_by TEXT REFERENCES users(id) ON DELETE SET NULL,
        invited_at TEXT NOT NULL,
        PRIMARY KEY (trip_id, user_id)
      )''');

    batch.execute('''
      CREATE TABLE stops (
        id                  TEXT PRIMARY KEY,
        trip_id             TEXT NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
        position            INTEGER NOT NULL,
        name                TEXT NOT NULL,
        address             TEXT,
        lat                 REAL,
        lng                 REAL,
        arrival_at          TEXT,
        departure_at        TEXT,
        transport_mode      TEXT,
        transport_notes     TEXT,
        accommodation_name  TEXT,
        accommodation_url   TEXT,
        accommodation_notes TEXT,
        created_at          TEXT NOT NULL,
        updated_at          TEXT NOT NULL
      )''');
    batch.execute('CREATE INDEX idx_stops_trip ON stops(trip_id, position)');

    batch.execute('''
      CREATE TABLE itinerary_items (
        id          TEXT PRIMARY KEY,
        stop_id     TEXT NOT NULL REFERENCES stops(id) ON DELETE CASCADE,
        title       TEXT NOT NULL,
        description TEXT,
        start_at    TEXT,
        end_at      TEXT,
        position    INTEGER NOT NULL DEFAULT 0,
        created_at  TEXT NOT NULL,
        updated_at  TEXT NOT NULL
      )''');
    batch.execute(
        'CREATE INDEX idx_items_stop ON itinerary_items(stop_id, position)');

    batch.execute('''
      CREATE TABLE notes (
        id                TEXT PRIMARY KEY,
        trip_id           TEXT NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
        stop_id           TEXT REFERENCES stops(id) ON DELETE CASCADE,
        itinerary_item_id TEXT REFERENCES itinerary_items(id) ON DELETE CASCADE,
        author_id         TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        content           TEXT NOT NULL,
        created_at        TEXT NOT NULL,
        updated_at        TEXT NOT NULL,
        CHECK ((stop_id IS NULL) != (itinerary_item_id IS NULL))
      )''');
    batch.execute('CREATE INDEX idx_notes_stop ON notes(stop_id)');
    batch.execute('CREATE INDEX idx_notes_item ON notes(itinerary_item_id)');

    batch.execute('''
      CREATE TABLE photos (
        id                TEXT PRIMARY KEY,
        trip_id           TEXT NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
        stop_id           TEXT REFERENCES stops(id) ON DELETE CASCADE,
        itinerary_item_id TEXT REFERENCES itinerary_items(id) ON DELETE CASCADE,
        uploader_id       TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        url               TEXT NOT NULL,
        caption           TEXT,
        created_at        TEXT NOT NULL,
        CHECK ((stop_id IS NULL) != (itinerary_item_id IS NULL))
      )''');
    batch.execute('CREATE INDEX idx_photos_stop ON photos(stop_id)');
    batch.execute('CREATE INDEX idx_photos_item ON photos(itinerary_item_id)');

    await batch.commit(noResult: true);
  }
}
