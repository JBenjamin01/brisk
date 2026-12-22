import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/presentation/car_detail_screen.dart';
import 'package:brisk/src/features/maintenance/data/in_memory_maintenance_repository.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:brisk/src/features/maintenance/presentation/maintenance_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  final sedan = Car(
    id: 's',
    name: 'Sedán',
    intervalDays: 3,
    lastStartedAt: DateTime(2026, 6, 9, 8),
  );

  ServiceRecord record(
    String id, {
    ServiceKind kind = ServiceKind.oil,
    DateTime? doneAt,
    String carId = 's',
    String? note,
  }) => ServiceRecord(
    id: id,
    carId: carId,
    kind: kind,
    doneAt: doneAt ?? DateTime(2026, 3, 12, 12),
    by: 'Luis',
    odometerKm: 45300,
    cost: 120.5,
    note: note,
  );

  Future<void> save(WidgetTester tester) async {
    final submit = find.byKey(const Key('serviceForm.submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
  }

  testWidgets('logs a service from the car detail', (tester) async {
    final maintenance = InMemoryMaintenanceRepository();
    await tester.pumpApp(
      const CarDetailScreen(carId: 's'),
      cars: [sedan],
      maintenance: maintenance,
    );

    await tester.tap(find.byKey(const Key('car.logService')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('serviceForm.kind.brakeFluid')));
    await tester.enterText(
      find.byKey(const Key('serviceForm.odometer')),
      '45300',
    );
    await tester.enterText(find.byKey(const Key('serviceForm.cost')), '80,5');
    await tester.enterText(
      find.byKey(const Key('serviceForm.note')),
      ' Taller ',
    );
    await save(tester);

    final saved = (await maintenance.fetchServices()).single;
    expect(saved.carId, 's');
    expect(saved.kind, ServiceKind.brakeFluid);
    expect(saved.doneAt, testNow);
    expect(saved.odometerKm, 45300);
    expect(saved.cost, 80.5);
    expect(saved.note, 'Taller');
    expect(find.text('Guardado: Líquido de frenos'), findsOneWidget);
  });

  testWidgets('checks the values and asks what was done for Other', (
    tester,
  ) async {
    final maintenance = InMemoryMaintenanceRepository();
    await tester.pumpApp(
      const MaintenanceScreen(carId: 's'),
      cars: [sedan],
      maintenance: maintenance,
    );

    await tester.tap(find.text('Registrar servicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('serviceForm.kind.other')));
    await tester.enterText(find.byKey(const Key('serviceForm.cost')), '12.345');
    await save(tester);

    expect(find.text('Escribe un monto como 120 o 120,50'), findsOneWidget);
    expect(find.text('Describe qué se hizo'), findsOneWidget);
    expect(await maintenance.fetchServices(), isEmpty);

    await tester.enterText(find.byKey(const Key('serviceForm.cost')), '');
    await tester.enterText(
      find.byKey(const Key('serviceForm.note')),
      'Plumillas',
    );
    await save(tester);

    expect((await maintenance.fetchServices()).single.note, 'Plumillas');
  });

  testWidgets('lists only this car, newest first, with its details', (
    tester,
  ) async {
    await tester.pumpApp(
      const MaintenanceScreen(carId: 's'),
      cars: [sedan],
      maintenance: InMemoryMaintenanceRepository(
        seed: [
          record('old', note: 'Taller Don Luis'),
          record(
            'new',
            kind: ServiceKind.fuel,
            doneAt: DateTime(2026, 6, 1, 12),
          ),
          record('other-car', carId: 'p'),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sedán'), findsOneWidget);
    final tiles = find.byType(ListTile);
    expect(tiles, findsNWidgets(2));
    expect(
      find.descendant(of: tiles.first, matching: find.text('Gasolina')),
      findsOneWidget,
    );
    expect(
      find.text('12 mar 2026 · 45.300 km · 120,50 · Luis\nTaller Don Luis'),
      findsOneWidget,
    );
  });

  testWidgets('deleting an entry can be undone', (tester) async {
    final maintenance = InMemoryMaintenanceRepository(seed: [record('a')]);
    await tester.pumpApp(
      const MaintenanceScreen(carId: 's'),
      cars: [sedan],
      maintenance: maintenance,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Borrar registro'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
    expect(find.textContaining('Aún no hay nada registrado'), findsOneWidget);

    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect((await maintenance.fetchServices()).single, record('a'));
    expect(find.byType(ListTile), findsOneWidget);
  });
}
