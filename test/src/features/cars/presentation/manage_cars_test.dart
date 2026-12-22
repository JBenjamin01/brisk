import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/domain/car_look.dart';
import 'package:brisk/src/features/cars/presentation/car_detail_screen.dart';
import 'package:brisk/src/features/cars/presentation/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  final sedan = Car(
    id: 's',
    name: 'Sedan',
    intervalDays: 3,
    lastStartedAt: DateTime(2026, 6, 9, 8),
    lastStartedBy: 'Ana',
  );

  Future<void> enterForm(
    WidgetTester tester, {
    String? name,
    String? interval,
  }) async {
    if (name != null) {
      await tester.enterText(find.byKey(const Key('carForm.name')), name);
    }
    if (interval != null) {
      await tester.enterText(
        find.byKey(const Key('carForm.interval')),
        interval,
      );
    }
    await tester.ensureVisible(find.byKey(const Key('carForm.submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('carForm.submit')));
    await tester.pumpAndSettle();
  }

  group('Add car', () {
    testWidgets('adds a car from the home screen', (tester) async {
      await tester.pumpApp(const HomeScreen());

      await tester.tap(find.text('Agregar auto'));
      await tester.pumpAndSettle();
      expect(find.text('Nuevo auto'), findsOneWidget);

      await enterForm(tester, name: '  Camioneta   gris ', interval: '4');

      expect(find.text('Camioneta gris'), findsWidgets);
      expect(find.text('Cada 4 días'), findsOneWidget);
    });

    testWidgets('picks the type and color', (tester) async {
      final repo = await tester.pumpApp(const HomeScreen());
      await tester.tap(find.text('Agregar auto'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('carForm.name')), 'Hilux');

      for (final key in ['carForm.type.pickup', 'carForm.color.red']) {
        await tester.ensureVisible(find.byKey(Key(key)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key(key)));
        await tester.pump();
      }
      await enterForm(tester);

      final car = (await repo.fetchCars()).single;
      expect(car.type, CarType.pickup);
      expect(car.color, CarColor.red);
    });

    testWidgets('validates the form', (tester) async {
      await tester.pumpApp(const HomeScreen());
      await tester.tap(find.text('Agregar auto'));
      await tester.pumpAndSettle();

      await enterForm(tester, name: '   ', interval: '0');

      expect(find.text('Escribe un nombre'), findsOneWidget);
      expect(find.text('Escribe un número del 1 al 60'), findsOneWidget);
    });

    testWidgets('stepper buttons change the interval within range', (
      tester,
    ) async {
      await tester.pumpApp(const HomeScreen());
      await tester.tap(find.text('Agregar auto'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Más días'));
      await tester.tap(find.byTooltip('Más días'));
      await tester.pump();
      expect(find.widgetWithText(TextFormField, '5'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('carForm.interval')), '1');
      await tester.tap(find.byTooltip('Menos días'));
      await tester.pump();
      expect(find.widgetWithText(TextFormField, '1'), findsOneWidget);
    });
  });

  group('Car detail', () {
    testWidgets('shows status and history, and records a start', (
      tester,
    ) async {
      final repo = await tester.pumpApp(
        const CarDetailScreen(carId: 's'),
        cars: [sedan],
      );
      await tester.runAsync(
        () => repo.recordStart('s', at: DateTime(2026, 6, 9, 8), by: 'Ana'),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Ana'), 100);

      expect(find.text('Historial'), findsOneWidget);
      expect(find.text('Toca en 2 días'), findsOneWidget);
      expect(find.text('Ana'), findsOneWidget);

      await tester.tap(find.text('Lo prendí'));
      await tester.pumpAndSettle();

      expect(find.text('Toca en 3 días'), findsOneWidget);
      expect(find.byTooltip('Borrar este registro'), findsNWidgets(2));
    });

    testWidgets('deleting a history entry recomputes the status', (
      tester,
    ) async {
      final repo = await tester.pumpApp(
        const CarDetailScreen(carId: 's'),
        cars: [sedan],
      );
      await tester.runAsync(
        () => repo.recordStart('s', at: DateTime(2026, 6, 9, 8), by: 'Ana'),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byTooltip('Borrar este registro'),
        100,
      );
      await tester.ensureVisible(find.byTooltip('Borrar este registro'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Borrar este registro'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Todavía no hay encendidos registrados.'),
        100,
      );
      await tester.scrollUntilVisible(find.text('Nunca encendido'), -100);
      expect(find.text('Nunca encendido'), findsOneWidget);
    });

    testWidgets('edits name and interval', (tester) async {
      await tester.pumpApp(const CarDetailScreen(carId: 's'), cars: [sedan]);

      await tester.tap(find.byTooltip('Editar'));
      await tester.pumpAndSettle();
      expect(find.text('Editar auto'), findsOneWidget);

      await enterForm(tester, name: 'Sedán azul', interval: '5');

      expect(find.text('Sedán azul'), findsWidgets);
      expect(find.text('Cada 5 días'), findsOneWidget);
    });

    testWidgets('deletes the car after confirmation', (tester) async {
      await tester.pumpApp(const CarDetailScreen(carId: 's'), cars: [sedan]);

      await tester.tap(find.byTooltip('Borrar auto'));
      await tester.pumpAndSettle();
      expect(find.text('¿Borrar Sedan?'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Sedan'), findsWidgets);

      await tester.tap(find.byTooltip('Borrar auto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Borrar'));
      await tester.pumpAndSettle();

      expect(find.text('Este auto ya no existe.'), findsOneWidget);
    });
  });
}
