import 'dart:typed_data';

import 'package:brisk/src/core/firebase/firebase_providers.dart';
import 'package:brisk/src/features/household/application/session_controller.dart';
import 'package:brisk/src/features/household/data/firestore_photo_repository.dart';
import 'package:brisk/src/features/household/data/photo_picker.dart';
import 'package:brisk/src/features/household/domain/photo_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Photos of the current household. Only available inside a household.
final photoRepositoryProvider = Provider<PhotoRepository>((ref) {
  final householdId = ref.watch(currentHouseholdIdProvider);
  if (householdId == null) {
    throw StateError('Photos are only available inside a household');
  }
  return FirestorePhotoRepository(
    ref.watch(firestoreProvider),
    householdId: householdId,
    uid: ref.watch(currentUidProvider).requireValue,
  );
});

/// Every photo of the current household by id; empty while loading.
final householdPhotosProvider = StreamProvider<Map<String, Uint8List>>(
  (ref) => ref.watch(photoRepositoryProvider).watchPhotos(),
);

final photoPickerProvider = Provider<PhotoPicker>(
  (ref) => const SystemPhotoPicker(),
);
