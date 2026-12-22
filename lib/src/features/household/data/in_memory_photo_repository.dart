import 'dart:async';
import 'dart:typed_data';

import 'package:brisk/src/features/household/domain/photo_repository.dart';

/// [PhotoRepository] kept in memory. Used in tests.
final class InMemoryPhotoRepository implements PhotoRepository {
  final _photos = <String, Uint8List>{};
  final _changes = StreamController<Map<String, Uint8List>>.broadcast();

  Map<String, Uint8List> get photos => Map.unmodifiable(_photos);

  @override
  Stream<Map<String, Uint8List>> watchPhotos() async* {
    yield Map.unmodifiable(_photos);
    yield* _changes.stream;
  }

  @override
  Future<void> setPhoto(String id, Uint8List jpeg) async {
    _photos[id] = jpeg;
    _changes.add(Map.unmodifiable(_photos));
  }

  @override
  Future<void> removePhoto(String id) async {
    _photos.remove(id);
    _changes.add(Map.unmodifiable(_photos));
  }

  Future<void> dispose() => _changes.close();
}
