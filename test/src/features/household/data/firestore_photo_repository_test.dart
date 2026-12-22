import 'dart:typed_data';

import 'package:brisk/src/core/exceptions.dart';
import 'package:brisk/src/features/household/data/firestore_household_repository.dart';
import 'package:brisk/src/features/household/data/firestore_photo_repository.dart';
import 'package:brisk/src/features/household/domain/photo_repository.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirestorePhotoRepository photos;
  final jpeg = Uint8List.fromList([1, 2, 3, 4]);

  setUp(() {
    db = FakeFirebaseFirestore();
    photos = FirestorePhotoRepository(db, householdId: 'h1', uid: 'ana');
  });

  test('stores, emits and removes photos', () async {
    await photos.setPhoto(PhotoIds.household, jpeg);
    await photos.setPhoto(PhotoIds.member('ana'), jpeg);

    final data = (await db.doc('households/h1/photos/household').get()).data()!;
    expect(data['updatedBy'], 'ana');
    expect((await photos.watchPhotos().first).keys, {
      'household',
      'member_ana',
    });

    await photos.removePhoto(PhotoIds.household);
    expect((await photos.watchPhotos().first).keys, {'member_ana'});
  });

  test('refuses photos over the limit', () {
    expect(
      () => photos.setPhoto(
        PhotoIds.household,
        Uint8List(PhotoRepository.maxBytes + 1),
      ),
      throwsA(isA<ValidationException>()),
    );
  });

  test('leaving the household takes your photo with you', () async {
    final households = FirestoreHouseholdRepository(db, uid: 'ana');
    final household = await households.create(name: 'Casa', memberName: 'Ana');
    final mine = FirestorePhotoRepository(
      db,
      householdId: household.id,
      uid: 'ana',
    );
    await mine.setPhoto(PhotoIds.member('ana'), jpeg);
    await mine.setPhoto(PhotoIds.household, jpeg);

    await households.leave(household.id);

    expect((await mine.watchPhotos().first).keys, {'household'});
  });
}
