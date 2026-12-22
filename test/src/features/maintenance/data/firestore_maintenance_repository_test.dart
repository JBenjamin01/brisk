import 'package:brisk/src/core/exceptions.dart';
import 'package:brisk/src/features/cars/data/firestore_car_repository.dart';
import 'package:brisk/src/features/maintenance/data/firestore_maintenance_repository.dart';
import 'package:brisk/src/features/maintenance/domain/service_plan.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreMaintenanceRepository repo;

  final march = DateTime(2026, 3, 12, 10);
  final may = DateTime(2026, 5, 2, 18);

  ServiceDraft draft({
    ServiceKind kind = ServiceKind.oil,
    DateTime? doneAt,
    int? odometerKm,
    double? cost,
    String? note,
  }) => (
    kind: kind,
    doneAt: doneAt ?? march,
    odometerKm: odometerKm,
    cost: cost,
    note: note,
  );

  setUp(() {
    db = FakeFirebaseFirestore();
    repo = FirestoreMaintenanceRepository(
      db,
      householdId: 'h1',
      uid: 'ana-uid',
    );
  });

  test('stores entries with the documented schema', () async {
    final record = await repo.addService(
      'car1',
      draft(odometerKm: 45300, cost: 120.5, note: '  Taller  '),
      by: ' Ana ',
    );

    final data = (await db.doc('households/h1/services/${record.id}').get())
        .data()!;
    expect(data['carId'], 'car1');
    expect(data['kind'], 'oil');
    expect((data['doneAt'] as Timestamp).toDate(), march);
    expect(data['odometerKm'], 45300);
    expect(data['cost'], 120.5);
    expect(data['note'], 'Taller');
    expect(data['by'], 'Ana');
    expect(data['uid'], 'ana-uid');
    expect(data.containsKey('recordedAt'), isTrue);
    expect(record.note, 'Taller');
  });

  test('lists every entry newest first', () async {
    await repo.addService('car1', draft(), by: 'Ana');
    await repo.addService(
      'car2',
      draft(kind: ServiceKind.fuel, doneAt: may),
      by: 'Luis',
    );

    final services = await repo.watchServices().first;
    expect(services.map((s) => s.kind), [ServiceKind.fuel, ServiceKind.oil]);
    expect(services.first.odometerKm, isNull);
    expect((await repo.fetchServices()).map((s) => s.carId), ['car2', 'car1']);
  });

  test('skips entries of kinds this version does not know', () async {
    await db.collection('households/h1/services').add({
      'carId': 'car1',
      'kind': 'nitro',
      'doneAt': Timestamp.fromDate(march),
    });
    await repo.addService('car1', draft(), by: 'Ana');

    expect((await repo.fetchServices()).single.kind, ServiceKind.oil);
  });

  test('validates values before writing', () async {
    for (final bad in [
      draft(odometerKm: -1),
      draft(cost: -1),
      draft(note: 'x' * 201),
    ]) {
      await expectLater(
        repo.addService('car1', bad, by: 'Ana'),
        throwsA(isA<ValidationException>()),
      );
    }
    expect(await repo.fetchServices(), isEmpty);
  });

  test('delete and restore keep the original id', () async {
    final record = await repo.addService('car1', draft(cost: 30), by: 'Ana');

    await repo.deleteService(record.id);
    expect(await repo.fetchServices(), isEmpty);

    await repo.restoreService(record);
    expect((await repo.fetchServices()).single, record);
  });

  group('plans', () {
    const plan = ServicePlan(
      carId: 'car1',
      kind: ServiceKind.oil,
      everyMonths: 6,
      everyKm: 5000,
    );

    test('are stored one per car and kind, and replaced on save', () async {
      await repo.savePlan(plan);
      final data = (await db.doc('households/h1/servicePlans/car1_oil').get())
          .data()!;
      expect(data['carId'], 'car1');
      expect(data['kind'], 'oil');
      expect(data['everyMonths'], 6);
      expect(data['everyKm'], 5000);
      expect(data.containsKey('updatedAt'), isTrue);

      const byKm = ServicePlan(
        carId: 'car1',
        kind: ServiceKind.oil,
        everyKm: 8000,
      );
      await repo.savePlan(byKm);
      expect(await repo.watchPlans().first, [byKm]);
      expect(await repo.fetchPlans(), [byKm]);
    });

    test('are validated and can be removed', () async {
      await expectLater(
        repo.savePlan(
          const ServicePlan(carId: 'car1', kind: ServiceKind.oil, everyKm: 50),
        ),
        throwsA(isA<ValidationException>()),
      );
      await expectLater(
        repo.savePlan(
          const ServicePlan(
            carId: 'car1',
            kind: ServiceKind.oil,
            everyMonths: 61,
          ),
        ),
        throwsA(isA<ValidationException>()),
      );

      await repo.savePlan(plan);
      await repo.deletePlan('car1', ServiceKind.oil);
      expect(await repo.fetchPlans(), isEmpty);
    });
  });

  test(
    "deleting a car removes its entries and plans, not other cars'",
    () async {
      final cars = FirestoreCarRepository(
        db,
        householdId: 'h1',
        uid: 'ana-uid',
      );
      final sedan = await cars.addCar(name: 'Sedan', intervalDays: 3);
      final pickup = await cars.addCar(name: 'Pickup', intervalDays: 3);
      await repo.addService(sedan.id, draft(), by: 'Ana');
      await repo.addService(pickup.id, draft(), by: 'Ana');

      await repo.savePlan(
        ServicePlan(carId: sedan.id, kind: ServiceKind.oil, everyMonths: 6),
      );
      await repo.savePlan(
        ServicePlan(carId: pickup.id, kind: ServiceKind.oil, everyMonths: 6),
      );

      await cars.deleteCar(sedan.id);

      expect((await repo.fetchServices()).single.carId, pickup.id);
      expect((await repo.fetchPlans()).single.carId, pickup.id);
    },
  );
}
