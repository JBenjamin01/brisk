import 'package:brisk/src/features/maintenance/domain/maintenance_summary.dart';
import 'package:brisk/src/features/maintenance/domain/service_plan.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 6, 10, 14);

  ServiceRecord entry(
    ServiceKind kind,
    DateTime doneAt, {
    int? km,
    String carId = 'c',
  }) => ServiceRecord(
    id: '${kind.name}-$doneAt',
    carId: carId,
    kind: kind,
    doneAt: doneAt,
    by: 'Ana',
    odometerKm: km,
  );

  PlanStatus status(
    ServicePlan plan,
    List<ServiceRecord> log, {
    DateTime? at,
  }) => PlanStatus(plan, MaintenanceSummary(log), at ?? now);

  const oilByTime = ServicePlan(
    carId: 'c',
    kind: ServiceKind.oil,
    everyMonths: 6,
  );
  const oilByKm = ServicePlan(carId: 'c', kind: ServiceKind.oil, everyKm: 5000);
  const oilBoth = ServicePlan(
    carId: 'c',
    kind: ServiceKind.oil,
    everyMonths: 6,
    everyKm: 5000,
  );

  group('addMonths', () {
    test('keeps the day of the month', () {
      expect(
        PlanStatus.addMonths(DateTime(2026, 3, 12), 6),
        DateTime(2026, 9, 12),
      );
      expect(
        PlanStatus.addMonths(DateTime(2026, 11, 5), 3),
        DateTime(2027, 2, 5),
      );
    });

    test('clamps to the end of shorter months', () {
      expect(
        PlanStatus.addMonths(DateTime(2026, 1, 31), 1),
        DateTime(2026, 2, 28),
      );
      expect(
        PlanStatus.addMonths(DateTime(2027, 12, 31), 2),
        DateTime(2028, 2, 29),
      );
    });
  });

  test('ids are one per car and kind', () {
    expect(oilBoth.id, 'c_oil');
    expect(ServicePlan.idFor('c', ServiceKind.brakeFluid), 'c_brakeFluid');
  });

  test('a kind never logged has nothing to count from', () {
    expect(status(oilBoth, const []).urgency, PlanUrgency.noRecord);
  });

  test('counts months from the day it was last done', () {
    final s = status(oilByTime, [
      entry(ServiceKind.oil, DateTime(2025, 9, 1, 8)),
      entry(ServiceKind.oil, DateTime(2026, 3, 12, 18)),
    ]);
    expect(s.dueDate, DateTime(2026, 9, 12));
    expect(s.kmLeft, isNull);
    expect(s.urgency, PlanUrgency.ok);
  });

  test('is soon from two weeks before and due on the day', () {
    final log = [entry(ServiceKind.oil, DateTime(2025, 12, 24))];
    expect(status(oilByTime, log).urgency, PlanUrgency.soon);
    expect(
      status(oilByTime, log, at: DateTime(2026, 6, 9)).urgency,
      PlanUrgency.ok,
    );
    expect(
      status(oilByTime, log, at: DateTime(2026, 6, 24, 7)).urgency,
      PlanUrgency.due,
    );
  });

  test('counts kilometers from the reading of the last time', () {
    final log = [
      entry(ServiceKind.oil, DateTime(2026, 3, 12), km: 40000),
      entry(ServiceKind.fuel, DateTime(2026, 6, 2), km: 43800),
    ];
    final s = status(oilByKm, log);
    expect(s.kmLeft, 1200);
    expect(s.dueDate, isNull);
    expect(s.urgency, PlanUrgency.ok);

    log.add(entry(ServiceKind.fuel, DateTime(2026, 6, 8), km: 44600));
    expect(status(oilByKm, log).urgency, PlanUrgency.soon);

    log.add(entry(ServiceKind.wash, DateTime(2026, 6, 9), km: 45100));
    expect(status(oilByKm, log).kmLeft, -100);
    expect(status(oilByKm, log).urgency, PlanUrgency.due);
  });

  test('distance alone is unknown without readings', () {
    final s = status(oilByKm, [entry(ServiceKind.oil, DateTime(2026, 3, 12))]);
    expect(s.urgency, PlanUrgency.unknown);
  });

  test('with both intervals, whichever comes first', () {
    final dueByKm = status(oilBoth, [
      entry(ServiceKind.oil, DateTime(2026, 5, 2), km: 40000),
      entry(ServiceKind.fuel, DateTime(2026, 6, 9), km: 45000),
    ]);
    expect(dueByKm.urgency, PlanUrgency.due);
    expect(dueByKm.dueDate, DateTime(2026, 11, 2));

    final dueByTime = status(oilBoth, [
      entry(ServiceKind.oil, DateTime(2025, 12, 2), km: 40000),
    ]);
    expect(dueByTime.urgency, PlanUrgency.due);
  });

  test('serviceDues lists the date of every plan with one', () {
    final dues = serviceDues(
      [
        oilByTime,
        oilByKm.withCar('other'),
        const ServicePlan(carId: 'c', kind: ServiceKind.tires, everyMonths: 12),
      ],
      [
        entry(ServiceKind.oil, DateTime(2026, 3, 12, 18)),
        entry(ServiceKind.oil, DateTime(2026, 1, 2), km: 100, carId: 'other'),
      ],
      now,
    );

    expect(dues, [
      (carId: 'c', kind: ServiceKind.oil, dueDate: DateTime(2026, 9, 12)),
    ]);
  });
}

extension on ServicePlan {
  ServicePlan withCar(String carId) => ServicePlan(
    carId: carId,
    kind: kind,
    everyMonths: everyMonths,
    everyKm: everyKm,
  );
}
