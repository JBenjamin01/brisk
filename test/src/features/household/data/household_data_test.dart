import 'package:brisk/src/core/clock.dart';
import 'package:brisk/src/core/exceptions.dart';
import 'package:brisk/src/features/household/data/in_memory_household_repository.dart';
import 'package:brisk/src/features/household/data/session_stores.dart';
import 'package:brisk/src/features/household/domain/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  group('InMemoryHouseholdRepository', () {
    late InMemoryHouseholdBackend backend;
    late InMemoryHouseholdRepository ana;
    late InMemoryHouseholdRepository luis;
    final clock = FixedClock(DateTime(2026, 6, 10));

    setUp(() {
      backend = InMemoryHouseholdBackend();
      ana = InMemoryHouseholdRepository(
        uid: 'ana',
        backend: backend,
        clock: clock,
      );
      luis = InMemoryHouseholdRepository(
        uid: 'luis',
        backend: backend,
        clock: clock,
      );
    });
    tearDown(() => backend.dispose());

    test('create makes the creator the first member', () async {
      final house = await ana.create(name: ' Casa ', memberName: 'Ana');

      expect(house.name, 'Casa');
      expect(house.joinCode.length, 8);
      final members = await ana.watchMembers(house.id).first;
      expect(members.single.displayName, 'Ana');
    });

    test('another device joins with the code, in any format', () async {
      final house = await ana.create(name: 'Casa', memberName: 'Ana');
      final messy =
          ' ${house.joinCode.substring(0, 4).toLowerCase()}-${house.joinCode.substring(4)} ';

      final joined = await luis.join(code: messy, memberName: 'Luis');

      expect(joined.id, house.id);
      final names = (await ana.watchMembers(house.id).first).map(
        (m) => m.displayName,
      );
      expect(names, ['Ana', 'Luis']);
    });

    test('joining with an unknown code fails', () {
      expect(
        () => luis.join(code: 'AAAA-BBBB', memberName: 'Luis'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('invalid display names are rejected', () {
      expect(
        () => ana.create(name: 'Casa', memberName: '  '),
        throwsA(isA<ValidationException>()),
      );
    });

    test('non-members cannot see the household', () async {
      final house = await ana.create(name: 'Casa', memberName: 'Ana');

      expect(await luis.watch(house.id).first, isNull);
      expect(await luis.watchMembers(house.id).first, isEmpty);
      expect(
        () => luis.rotateCode(house.id),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('rotating the code invalidates the old one', () async {
      final house = await ana.create(name: 'Casa', memberName: 'Ana');

      final newCode = await ana.rotateCode(house.id);

      expect(newCode, isNot(house.joinCode));
      expect((await ana.watch(house.id).first)!.joinCode, newCode);
      expect(
        () => luis.join(code: house.joinCode, memberName: 'Luis'),
        throwsA(isA<NotFoundException>()),
      );
      expect((await luis.join(code: newCode, memberName: 'Luis')).id, house.id);
    });

    test('updates the display name', () async {
      final house = await ana.create(name: 'Casa', memberName: 'Ana');
      await ana.updateDisplayName(house.id, 'Ana María');
      expect(
        (await ana.watchMembers(house.id).first).single.displayName,
        'Ana María',
      );
    });

    test('leaving removes only that member', () async {
      final house = await ana.create(name: 'Casa', memberName: 'Ana');
      await luis.join(code: house.joinCode, memberName: 'Luis');

      await luis.leave(house.id);

      expect(await luis.watch(house.id).first, isNull);
      expect((await ana.watchMembers(house.id).first).single.uid, 'ana');
    });
  });

  group('Session stores', () {
    test('shared preferences store round-trips and clears', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final store = SharedPreferencesSessionStore();

      expect(await store.load(), Session.empty);

      await store.save(const Session(householdId: 'h', displayName: 'Ana'));
      expect(
        await store.load(),
        const Session(householdId: 'h', displayName: 'Ana'),
      );

      await store.save(const Session(displayName: 'Ana'));
      expect((await store.load()).householdId, isNull);

      await store.clear();
      expect(await store.load(), Session.empty);
    });

    test('in-memory store', () async {
      final store = InMemorySessionStore();
      await store.save(const Session(householdId: 'h', displayName: 'Ana'));
      expect((await store.load()).isInHousehold, isTrue);
      await store.clear();
      expect(await store.load(), Session.empty);
    });
  });
}
