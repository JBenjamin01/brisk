import 'dart:typed_data';

import 'package:brisk/src/core/exceptions.dart';
import 'package:brisk/src/features/household/domain/photo_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// [PhotoRepository] backed by `households/{householdId}/photos`.
final class FirestorePhotoRepository implements PhotoRepository {
  new(this._db, {required this.householdId, required this.uid});

  final FirebaseFirestore _db;
  final String householdId;
  final String uid;

  CollectionReference<Map<String, dynamic>> get _photos =>
      _db.collection('households/$householdId/photos');

  @override
  Stream<Map<String, Uint8List>> watchPhotos() => _photos.snapshots().map(
    (snap) => {
      for (final doc in snap.docs)
        if (doc.data()['data'] case final Blob blob) doc.id: blob.bytes,
    },
  );

  @override
  Future<void> setPhoto(String id, Uint8List jpeg) async {
    if (jpeg.length > PhotoRepository.maxBytes) {
      throw const ValidationException('Photo too large');
    }
    await _guard(
      _photos.doc(id).set({
        'data': Blob(jpeg),
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      }),
    );
  }

  @override
  Future<void> removePhoto(String id) => _guard(_photos.doc(id).delete());

  static Future<T> _guard<T>(Future<T> future) async {
    try {
      return await future;
    } on FirebaseException catch (error) {
      throw StorageException(error.message ?? error.code, cause: error);
    }
  }
}
