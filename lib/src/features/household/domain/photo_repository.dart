import 'dart:typed_data';

/// Ids of the photos of a household.
abstract final class PhotoIds {
  /// The household's own photo.
  static const household = 'household';

  /// The profile photo of the member with [uid].
  static String member(String uid) => 'member_$uid';
}

/// Photos of the current household: its own and its members'.
///
/// Photos are small square JPEGs (see `PhotoProcessing`) stored in Firestore,
/// so they sync with the rest of the household's data at no extra cost.
abstract interface class PhotoRepository {
  /// Largest photo accepted, in bytes (the security rules enforce it too).
  static const int maxBytes = 100 * 1024;

  /// Emits every photo by id now and after every change.
  Stream<Map<String, Uint8List>> watchPhotos();

  /// Stores [jpeg] as the photo [id], replacing the previous one.
  Future<void> setPhoto(String id, Uint8List jpeg);

  Future<void> removePhoto(String id);
}
