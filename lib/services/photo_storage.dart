import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Keeps picked photos inside the app's own storage so they survive even if
/// the original is deleted from the gallery. The database stores a path
/// relative to the documents folder (the absolute path can change between
/// app updates on iOS).
class PhotoStorage {
  String? _base;

  Future<String> basePath() async =>
      _base ??= (await getApplicationDocumentsDirectory()).path;

  /// Copies [picked] into app storage and returns its relative path.
  Future<String> save(XFile picked) async {
    final base = await basePath();
    final dir = Directory(p.join(base, 'photos'));
    if (!await dir.exists()) await dir.create(recursive: true);

    var ext = p.extension(picked.name);
    if (ext.isEmpty) ext = '.jpg';
    final name = '${const Uuid().v4()}$ext';

    await picked.saveTo(p.join(dir.path, name));
    return 'photos/$name';
  }

  Future<void> delete(String relativePath) async {
    try {
      final file = File(p.join(await basePath(), relativePath));
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}
