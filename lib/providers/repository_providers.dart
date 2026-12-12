import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../data/local/sqlite_repositories.dart';
import '../repositories/repositories.dart';

/// Overridden in main() with the opened database.
final databaseProvider = Provider<Database>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);

final tripRepositoryProvider = Provider<TripRepository>(
    (ref) => SqliteTripRepository(ref.watch(databaseProvider)));

final stopRepositoryProvider = Provider<StopRepository>(
    (ref) => SqliteStopRepository(ref.watch(databaseProvider)));

final itineraryRepositoryProvider = Provider<ItineraryRepository>(
    (ref) => SqliteItineraryRepository(ref.watch(databaseProvider)));

final noteRepositoryProvider = Provider<NoteRepository>(
    (ref) => SqliteNoteRepository(ref.watch(databaseProvider)));

final photoRepositoryProvider = Provider<PhotoRepository>(
    (ref) => SqlitePhotoRepository(ref.watch(databaseProvider)));

final memberRepositoryProvider = Provider<MemberRepository>(
    (ref) => SqliteMemberRepository(ref.watch(databaseProvider)));

final userRepositoryProvider = Provider<UserRepository>(
    (ref) => SqliteUserRepository(ref.watch(databaseProvider)));
