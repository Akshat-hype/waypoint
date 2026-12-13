import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../core/local_user.dart';
import '../models/note.dart';
import '../models/photo.dart';
import '../repositories/repositories.dart';
import '../services/photo_storage.dart';
import 'repository_providers.dart';

/// What a note or photo is attached to: exactly one of stopId / itemId is set.
typedef AttachTarget = ({String tripId, String? stopId, String? itemId});

final photoStorageProvider = Provider<PhotoStorage>((ref) => PhotoStorage());

/// App documents folder (photo paths in the database are relative to it).
final docsDirProvider =
    FutureProvider<String>((ref) => ref.read(photoStorageProvider).basePath());

// ---------------- Notes ----------------

class NotesNotifier extends FamilyAsyncNotifier<List<Note>, AttachTarget> {
  NoteRepository get _repo => ref.read(noteRepositoryProvider);

  Future<List<Note>> _load() => arg.stopId != null
      ? _repo.getByStop(arg.stopId!)
      : _repo.getByItem(arg.itemId!);

  @override
  Future<List<Note>> build(AttachTarget arg) => _load();

  Future<void> add(String content) async {
    final now = DateTime.now();
    await _repo.save(Note(
      id: const Uuid().v4(),
      tripId: arg.tripId,
      stopId: arg.stopId,
      itineraryItemId: arg.itemId,
      authorId: localUserId,
      content: content,
      createdAt: now,
      updatedAt: now,
    ));
    state = AsyncData(await _load());
  }

  Future<void> edit(Note note, String content) async {
    await _repo.save(note.copyWith(content: content));
    state = AsyncData(await _load());
  }

  Future<void> remove(String id) async {
    await _repo.delete(id);
    state = AsyncData(await _load());
  }
}

final notesProvider =
    AsyncNotifierProvider.family<NotesNotifier, List<Note>, AttachTarget>(
        NotesNotifier.new);

// ---------------- Photos ----------------

class PhotosNotifier extends FamilyAsyncNotifier<List<Photo>, AttachTarget> {
  PhotoRepository get _repo => ref.read(photoRepositoryProvider);

  Future<List<Photo>> _load() => arg.stopId != null
      ? _repo.getByStop(arg.stopId!)
      : _repo.getByItem(arg.itemId!);

  @override
  Future<List<Photo>> build(AttachTarget arg) => _load();

  Future<void> addPicked(List<XFile> files) async {
    final storage = ref.read(photoStorageProvider);
    for (final f in files) {
      final path = await storage.save(f);
      await _repo.save(Photo(
        id: const Uuid().v4(),
        tripId: arg.tripId,
        stopId: arg.stopId,
        itineraryItemId: arg.itemId,
        uploaderId: localUserId,
        url: path,
        createdAt: DateTime.now(),
      ));
    }
    state = AsyncData(await _load());
  }

  Future<void> remove(Photo photo) async {
    await _repo.delete(photo.id);
    await ref.read(photoStorageProvider).delete(photo.url);
    state = AsyncData(await _load());
  }
}

final photosProvider =
    AsyncNotifierProvider.family<PhotosNotifier, List<Photo>, AttachTarget>(
        PhotosNotifier.new);
