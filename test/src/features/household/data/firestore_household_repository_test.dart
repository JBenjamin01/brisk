import 'package:brisk/src/core/exceptions.dart';
import 'package:brisk/src/core/firebase/auth_service.dart';
import 'package:brisk/src/features/household/data/firestore_household_repository.dart';
import 'package:brisk/src/features/household/domain/join_code.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreHouseholdRepository ana;
  late FirestoreHouseholdRepository luis;

  setUp(() {
    db = FakeFirebaseFirestore();
    ana = FirestoreHouseholdRepository(db, uid: 'ana');
    luis = FirestoreHouseholdRepository(db, uid: 'luis');
  });

  test(
    'create writes household, join code and first member together',
    () async {
      final house = await ana.create(name: ' Casa ', memberName: 'Ana');

      expect(JoinCode.isValid(house.joinCode), isTrue);
      final data = (await db.doc('households/${house.id}').get()).data()!;
      expect(data['name'], 'Casa');
      expect(data['createdBy'], 'ana');
      expect((await db.doc('joinCodes/${house.joinCode}').get()).data(), {
        'householdId': house.id,
      });
      final member = (await db.doc('households/${house.id}/members/ana').get())
          .data()!;
      expect(member['displayName'], 'Ana');
      expect(member['joinCode'], house.joinCode);
    },
  );

  test('join finds the household from a code typed in any format', () async {
    final house = await ana.create(name: 'Casa', memberName: 'Ana');
    final typed =
        '${house.joinCode.substring(0, 4).toLowerCase()}-${house.joinCode.substring(4)}';

    final joined = await luis.join(code: typed, memberName: 'Luis');

    expect(joined, house);
    final members = await ana.watchMembers(house.id).first;
    expect(members.map((m) => m.displayName), containsAll(['Ana', 'Luis']));
  });

  test('join rejects unknown or malformed codes', () {
    expect(
      () => luis.join(code: 'AAAA-BBBB', memberName: 'Luis'),
      throwsA(isA<NotFoundException>()),
    );
    expect(
      () => luis.join(code: '123', memberName: 'Luis'),
      throwsA(isA<NotFoundException>()),
    );
  });

  test('join and create validate the display name', () {
    expect(
      () => ana.create(name: 'Casa', memberName: ' '),
      throwsA(isA<ValidationException>()),
    );
  });

  test('rotating the code replaces the lookup entry', () async {
    final house = await ana.create(name: 'Casa', memberName: 'Ana');

    final code = await ana.rotateCode(house.id);

    expect(code, isNot(house.joinCode));
    expect((await db.doc('joinCodes/${house.joinCode}').get()).exists, isFalse);
    expect((await db.doc('joinCodes/$code').get()).data(), {
      'householdId': house.id,
    });
    expect((await ana.watch(house.id).first)!.joinCode, code);
    expect(() => ana.rotateCode('missing'), throwsA(isA<NotFoundException>()));
  });

  test('members rename themselves and can leave', () async {
    final house = await ana.create(name: 'Casa', memberName: 'Ana');
    await luis.join(code: house.joinCode, memberName: 'Luis');

    await luis.updateDisplayName(house.id, 'Luis F.');
    expect(
      (await db.doc('households/${house.id}/members/luis').get())
          .data()!['displayName'],
      'Luis F.',
    );

    await luis.leave(house.id);
    expect(
      (await db.doc('households/${house.id}/members/luis').get()).exists,
      isFalse,
    );
  });

  test('watch emits null for a missing household', () async {
    expect(await ana.watch('missing').first, isNull);
  });

  group('AuthService', () {
    test('signs in anonymously once and reuses the user', () async {
      final auth = MockFirebaseAuth();
      final service = AuthService(auth);

      final uid = await service.ensureSignedIn();

      expect(uid, isNotEmpty);
      expect(await service.ensureSignedIn(), uid);
    });
  });
}
