import 'package:brisk/src/features/maintenance/domain/maintenance_summary.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ServiceRecord entry(
    String id,
    ServiceKind kind,
    DateTime doneAt, {
    int? km,
  }) => ServiceRecord(
    id: id,
    carId: 'c',
    kind: kind,
    doneAt: doneAt,
    by: 'Ana',
    odometerKm: km,
  );

  test('keeps the latest entry of each kind, most recent kind first', () {
    final summary = MaintenanceSummary([
      entry('oil-old', ServiceKind.oil, DateTime(2025, 9, 2), km: 40000),
      entry('fuel', ServiceKind.fuel, DateTime(2026, 6, 4), km: 45200),
      entry('oil-new', ServiceKind.oil, DateTime(2026, 3, 2), km: 43000),
    ]);

    expect(summary.kinds, [ServiceKind.fuel, ServiceKind.oil]);
    expect(summary.latestByKind[ServiceKind.oil]!.id, 'oil-new');
    expect(summary.isEmpty, isFalse);
  });

  test('the odometer is the highest reading, even from an older entry', () {
    final summary = MaintenanceSummary([
      entry('a', ServiceKind.wash, DateTime(2026, 6, 2)),
      entry('b', ServiceKind.fuel, DateTime(2026, 6, 2, 8), km: 45200),
      entry('c', ServiceKind.tires, DateTime(2026, 6, 3), km: 45100),
    ]);

    expect(summary.odometerKm, 45200);
  });

  test('an empty log has nothing to show', () {
    final summary = MaintenanceSummary(const []);
    expect(summary.isEmpty, isTrue);
    expect(summary.odometerKm, isNull);
  });
}
