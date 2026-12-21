import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/presentation/home_screen.dart';
import 'package:brisk/src/features/cars/presentation/widgets/car_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  group('HomeScreen', () {
    testWidgets('shows the empty state when there are no cars', (tester) async {
      await tester.pumpApp(const HomeScreen());

      expect(find.text('Todavía no hay autos'), findsOneWidget);
    });

    testWidgets('summarizes pending cars and sorts them by urgency', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 6000);
      addTearDown(tester.view.reset);
      await tester.pumpApp(
        const HomeScreen(),
        cars: [
          Car(
            id: '1',
            name: 'Sedan',
            intervalDays: 3,
            lastStartedAt: DateTime(2026, 6, 10, 8),
            lastStartedBy: 'Ana',
          ),
          Car(
            id: '2',
            name: 'Pickup',
            intervalDays: 3,
            lastStartedAt: DateTime(2026, 6, 5, 8),
            lastStartedBy: 'Luis',
          ),
          Car(
            id: '3',
            name: 'Moto',
            intervalDays: 2,
            lastStartedAt: DateTime(2026, 6, 8, 19),
          ),
        ],
      );

      expect(find.text('Hay que prender 2 autos'), findsOneWidget);
      expect(find.text('Pickup · Moto'), findsOneWidget);

      final names = tester
          .widgetList<CarCard>(find.byType(CarCard))
          .map((c) => c.schedule.car.name)
          .toList();
      expect(names, ['Pickup', 'Moto', 'Sedan']);

      expect(find.text('2 días de atraso'), findsOneWidget);
      expect(find.text('Toca hoy'), findsOneWidget);
      expect(find.text('Toca en 3 días'), findsOneWidget);
      expect(find.textContaining('Última vez: Hoy'), findsOneWidget);
    });

    testWidgets('says all good when nothing is due', (tester) async {
      await tester.pumpApp(
        const HomeScreen(),
        cars: [
          Car(
            id: '1',
            name: 'Sedan',
            intervalDays: 3,
            lastStartedAt: DateTime(2026, 6, 9, 8),
          ),
        ],
      );

      expect(
        find.text('Todo al día: hoy no toca prender nada'),
        findsOneWidget,
      );
    });

    testWidgets('never-started cars are flagged', (tester) async {
      await tester.pumpApp(
        const HomeScreen(),
        cars: const [Car(id: '1', name: 'Nuevo', intervalDays: 3)],
        locale: const Locale('en'),
      );

      expect(find.text('1 car needs starting'), findsOneWidget);
      expect(find.text('Never started'), findsOneWidget);
      expect(find.text('No starts recorded yet'), findsOneWidget);
    });

    testWidgets('updates when the repository changes', (tester) async {
      final repo = await tester.pumpApp(const HomeScreen());

      await repo.addCar(name: 'Sedan', intervalDays: 3);
      await tester.pumpAndSettle();

      expect(find.byType(CarCard), findsOneWidget);
      expect(find.text('Hay que prender 1 auto'), findsOneWidget);
    });
  });
}
