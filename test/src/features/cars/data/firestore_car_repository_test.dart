import 'package:brisk/src/core/exceptions.dart';
import 'package:brisk/src/features/cars/data/firestore_car_repository.dart';
import 'package:brisk/src/features/cars/domain/car_look.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreCarRepository repo;

  final day1 = DateTime(2026, 6, 1, 9);
  final day2 = DateTime(2026, 6, 2, 9);
  final day3 = DateTime(2026, 6, 3, 9);

  setUp(() {
    db = FakeFirebaseFirestore();
    repo = FirestoreCarRepository(db, householdId: 'h1', uid: 'ana-uid');
  });

  test('stores cars under the household with the documented schema', () async {
    final car = await repo.addCar(name: '  Gray   pickup ', intervalDays: 3);

    final data = (await db.doc('households/h1/cars/${car.id}').get()).data()!;
    expect(data['name'], 'Gray pickup');
    expect(data['intervalDays'], 3);
    expect(data['lastStartedAt'], isNull);
    expect(data.containsKey('createdAt'), isTrue);

    final cars = await repo.watchCars().first;
    expect(cars.single.name, 'Gray pickup');
    expect((await repo.fetchCars()).single.id, car.id);
  });

  test('stores the type and color, and updates them', () async {
    final car = await repo.addCar(
      name: 'Pickup',
      intervalDays: 3,
      type: CarType.pickup,
      color: CarColor.red,
    );
    final data = (await db.doc('households/h1/cars/${car.id}').get()).data()!;
    expect(data['type'], 'pickup');
    expect(data['color'], 'red');

    await repo.updateCar(car.id, color: CarColor.navy);
    final updated = (await repo.watchCars().first).single;
    expect(updated.type, CarType.pickup);
    expect(updated.color, CarColor.navy);
  });

  test('cars from before 1.3.0 get the default look', () async {
    await db.doc('households/h1/cars/old').set({
      'name': 'Old',
      'intervalDays': 3,
      'lastStartedAt': null,
      'lastStartedBy': null,
      'lastStartId': null,
    });
    final car = (await repo.fetchCars()).single;
    expect(car.type, CarType.sedan);
    expect(car.color, CarColor.silver);
  });

  test('validates input before writing', () {
    expect(
      () => repo.addCar(name: '', intervalDays: 3),
      throwsA(isA<ValidationException>()),
    );
    expect(
      () => repo.addCar(name: 'A', intervalDays: 99),
      throwsA(isA<ValidationException>()),
    );
  });

  test('updates only the given fields', () async {
    final car = await repo.addCar(name: 'Sedan', intervalDays: 3);

    await repo.updateCar(car.id, intervalDays: 5);
    await repo.updateCar(car.id, name: 'Blue sedan');

    final updated = (await repo.watchCars().first).single;
    expect(updated.name, 'Blue sedan');
    expect(updated.intervalDays, 5);
    expect(
      () => repo.updateCar('missing', name: 'X'),
      throwsA(isA<NotFoundException>()),
    );
  });

  test(
    'records starts with the device uid and keeps the latest on the car',
    () async {
      final car = await repo.addCar(name: 'Sedan', intervalDays: 3);

      await repo.recordStart(car.id, at: day2, by: 'Ana');
      final backdated = await repo.recordStart(car.id, at: day1, by: 'Luis');

      final updated = (await repo.watchCars().first).single;
      expect(updated.lastStartedAt, day2);
      expect(updated.lastStartedBy, 'Ana');

      final start =
          (await db
                  .doc('households/h1/cars/${car.id}/starts/${backdated.id}')
                  .get())
              .data()!;
      expect(start['uid'], 'ana-uid');
      expect(start['startedBy'], 'Luis');

      final history = await repo.watchHistory(car.id).first;
      expect(history.map((s) => s.startedBy), ['Ana', 'Luis']);
    },
  );

  test('history respects the limit', () async {
    final car = await repo.addCar(name: 'Sedan', intervalDays: 3);
    for (var i = 0; i < 4; i++) {
      await repo.recordStart(
        car.id,
        at: day1.add(Duration(hours: i)),
        by: 'Ana',
      );
    }
    expect((await repo.watchHistory(car.id, limit: 2).first).length, 2);
  });

  test('deleting the latest start restores the previous one', () async {
    final car = await repo.addCar(name: 'Sedan', intervalDays: 3);
    await repo.recordStart(car.id, at: day1, by: 'Ana');
    final latest = await repo.recordStart(car.id, at: day3, by: 'Luis');

    await repo.deleteStart(car.id, latest.id);

    final updated = (await repo.watchCars().first).single;
    expect(updated.lastStartedAt, day1);
    expect(updated.lastStartedBy, 'Ana');
  });

  test('deleting the only start clears the car', () async {
    final car = await repo.addCar(name: 'Sedan', intervalDays: 3);
    final start = await repo.recordStart(car.id, at: day1, by: 'Ana');

    await repo.deleteStart(car.id, start.id);

    expect((await repo.watchCars().first).single.hasBeenStarted, isFalse);
  });

  test('deleting a car removes its history', () async {
    final car = await repo.addCar(name: 'Sedan', intervalDays: 3);
    await repo.recordStart(car.id, at: day1, by: 'Ana');

    await repo.deleteCar(car.id);

    expect(await repo.watchCars().first, isEmpty);
    expect(
      (await db.collection('households/h1/cars/${car.id}/starts').get()).docs,
      isEmpty,
    );
    expect(
      () => repo.recordStart(car.id, at: day1, by: 'Ana'),
      throwsA(isA<NotFoundException>()),
    );
  });
}
