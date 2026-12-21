import 'package:brisk/src/core/exceptions.dart';
import 'package:brisk/src/core/ids.dart';
import 'package:brisk/src/features/cars/data/in_memory_car_repository.dart';
import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:flutter_test/flutter_test.dart';

final class _SequentialIds implements IdGenerator {
  int _n = 0;

  @override
  String next() => 'id${_n++}';
}

void main() {
  late InMemoryCarRepository repo;

  setUp(() => repo = InMemoryCarRepository(ids: _SequentialIds()));
  tearDown(() => repo.dispose());

  final day1 = DateTime(2026, 6, 1, 9);
  final day2 = DateTime(2026, 6, 2, 9);
  final day3 = DateTime(2026, 6, 3, 9);

  group('cars', () {
    test('fetchCars returns the current cars once', () async {
      expect(await repo.fetchCars(), isEmpty);
      final car = await repo.addCar(name: 'Sedán', intervalDays: 2);
      expect(await repo.fetchCars(), [car]);
    });

    test(
      'watchCars emits the current list immediately and after changes',
      () async {
        final emissions = <List<Car>>[];
        final sub = repo.watchCars().listen(emissions.add);

        await repo.addCar(name: '  Gray   pickup ', intervalDays: 3);
        await pumpEventQueue();
        await sub.cancel();

        expect(emissions.first, isEmpty);
        expect(emissions.last.single.name, 'Gray pickup');
        expect(emissions.last.single.lastStartedAt, isNull);
      },
    );

    test('seeded cars are available', () async {
      final seeded = InMemoryCarRepository(
        seed: const [Car(id: 'a', name: 'A', intervalDays: 2)],
      );
      expect((await seeded.watchCars().first).single.id, 'a');
      await seeded.dispose();
    });

    test('addCar rejects invalid input', () {
      expect(
        () => repo.addCar(name: ' ', intervalDays: 3),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => repo.addCar(name: 'Car', intervalDays: 0),
        throwsA(isA<ValidationException>()),
      );
    });

    test('updateCar changes only given fields', () async {
      final car = await repo.addCar(name: 'Sedan', intervalDays: 3);

      await repo.updateCar(car.id, intervalDays: 5);
      var updated = (await repo.watchCars().first).single;
      expect(updated.name, 'Sedan');
      expect(updated.intervalDays, 5);

      await repo.updateCar(car.id, name: 'Blue sedan');
      updated = (await repo.watchCars().first).single;
      expect(updated.name, 'Blue sedan');
      expect(updated.intervalDays, 5);
    });

    test('updateCar validates and requires an existing car', () async {
      final car = await repo.addCar(name: 'Sedan', intervalDays: 3);
      expect(
        () => repo.updateCar(car.id, intervalDays: 99),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => repo.updateCar('missing', name: 'X'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('deleteCar removes the car and its history', () async {
      final car = await repo.addCar(name: 'Sedan', intervalDays: 3);
      await repo.recordStart(car.id, at: day1, by: 'Ana');

      await repo.deleteCar(car.id);

      expect(await repo.watchCars().first, isEmpty);
      expect(await repo.watchHistory(car.id).first, isEmpty);
      expect(() => repo.deleteCar(car.id), throwsA(isA<NotFoundException>()));
    });
  });

  group('starts', () {
    test('recordStart updates the car and history (newest first)', () async {
      final car = await repo.addCar(name: 'Sedan', intervalDays: 3);

      await repo.recordStart(car.id, at: day1, by: 'Ana');
      await repo.recordStart(car.id, at: day2, by: 'Luis');

      final updated = (await repo.watchCars().first).single;
      expect(updated.lastStartedAt, day2);
      expect(updated.lastStartedBy, 'Luis');

      final history = await repo.watchHistory(car.id).first;
      expect(history.map((s) => s.startedBy), ['Luis', 'Ana']);
    });

    test('a back-dated start does not move the last start backwards', () async {
      final car = await repo.addCar(name: 'Sedan', intervalDays: 3);
      await repo.recordStart(car.id, at: day3, by: 'Ana');

      await repo.recordStart(car.id, at: day1, by: 'Luis');

      final updated = (await repo.watchCars().first).single;
      expect(updated.lastStartedAt, day3);
      expect(updated.lastStartedBy, 'Ana');
      expect((await repo.watchHistory(car.id).first).length, 2);
    });

    test(
      'a back-dated start keeps a seeded last start that has no history',
      () async {
        final seeded = InMemoryCarRepository(
          seed: [
            Car(
              id: 'a',
              name: 'A',
              intervalDays: 2,
              lastStartedAt: day3,
              lastStartedBy: 'Ana',
            ),
          ],
        );
        await seeded.recordStart('a', at: day1, by: 'Luis');
        expect((await seeded.watchCars().first).single.lastStartedAt, day3);
        await seeded.dispose();
      },
    );

    test('watchHistory respects the limit', () async {
      final car = await repo.addCar(name: 'Sedan', intervalDays: 3);
      for (var i = 0; i < 5; i++) {
        await repo.recordStart(
          car.id,
          at: day1.add(Duration(hours: i)),
          by: 'Ana',
        );
      }
      expect((await repo.watchHistory(car.id, limit: 3).first).length, 3);
    });

    test('deleteStart undoes the latest start', () async {
      final car = await repo.addCar(name: 'Sedan', intervalDays: 3);
      await repo.recordStart(car.id, at: day1, by: 'Ana');
      final latest = await repo.recordStart(car.id, at: day2, by: 'Luis');

      await repo.deleteStart(car.id, latest.id);

      final updated = (await repo.watchCars().first).single;
      expect(updated.lastStartedAt, day1);
      expect(updated.lastStartedBy, 'Ana');
    });

    test('deleting the only start clears the last start', () async {
      final car = await repo.addCar(name: 'Sedan', intervalDays: 3);
      final start = await repo.recordStart(car.id, at: day1, by: 'Ana');

      await repo.deleteStart(car.id, start.id);

      final updated = (await repo.watchCars().first).single;
      expect(updated.hasBeenStarted, isFalse);
      expect(updated.lastStartedBy, isNull);
    });

    test('starts require an existing car', () {
      expect(
        () => repo.recordStart('missing', at: day1, by: 'Ana'),
        throwsA(isA<NotFoundException>()),
      );
      expect(
        () => repo.deleteStart('missing', 'x'),
        throwsA(isA<NotFoundException>()),
      );
    });
  });

  group('support', () {
    test('RandomIdGenerator produces distinct ids of fixed length', () {
      final ids = RandomIdGenerator();
      final a = ids.next();
      expect(a.length, RandomIdGenerator.length);
      expect(a, isNot(ids.next()));
    });

    test('exceptions describe themselves', () {
      expect(const NotFoundException('x').toString(), 'x');
      expect(const StorageException('y', cause: 1).cause, 1);
    });
  });
}
