import 'package:brisk/src/core/clock.dart';
import 'package:brisk/src/core/exceptions.dart';
import 'package:brisk/src/features/cars/data/in_memory_car_repository.dart';
import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/domain/car_repository.dart';
import 'package:brisk/src/features/cars/domain/start_record.dart';
import 'package:brisk/src/features/cars/presentation/car_actions.dart';
import 'package:brisk/src/features/cars/presentation/home_screen.dart';
import 'package:brisk/src/features/settings/application/app_preferences_providers.dart';
import 'package:brisk/src/features/settings/domain/app_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fake_start_sound.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  final overdue = Car(
    id: 'p',
    name: 'Pickup',
    intervalDays: 3,
    lastStartedAt: DateTime(2026, 6, 1, 8),
    lastStartedBy: 'Luis',
  );

  group('CarActions', () {
    test('records starts with the member name and clock time', () async {
      final repo = InMemoryCarRepository(seed: [overdue]);
      final actions = CarActions(repo, FixedClock(testNow), () => '  Ana ');

      final record = await actions.startNow('p');

      expect(record.startedAt, testNow);
      expect(record.startedBy, 'Ana');
      final car = (await repo.watchCars().first).single;
      expect(car.lastStartedBy, 'Ana');

      await actions.undoStart(record);
      expect((await repo.watchCars().first).single.lastStartedAt, isNull);
      await repo.dispose();
    });

    test('records an empty name when no member is set', () async {
      final repo = InMemoryCarRepository(seed: [overdue]);
      final record = await CarActions(
        repo,
        FixedClock(testNow),
        () => null,
      ).startNow('p');
      expect(record.startedBy, isEmpty);
      await repo.dispose();
    });
  });

  group('Record a start from the home screen', () {
    testWidgets('tapping the button records the start and offers undo', (
      tester,
    ) async {
      await tester.pumpApp(const HomeScreen(), cars: [overdue]);
      expect(find.text('Hay que prender 1 auto'), findsOneWidget);

      await tester.tap(find.text('Lo prendí'));
      await tester.pumpAndSettle();

      expect(find.text('Pickup: encendido registrado'), findsOneWidget);
      expect(
        find.text('Todo al día: hoy no toca prender nada'),
        findsOneWidget,
      );
      expect(find.textContaining('Última vez: Hoy'), findsOneWidget);

      await tester.tap(find.text('Deshacer'));
      await tester.pumpAndSettle();

      expect(find.text('Hay que prender 1 auto'), findsOneWidget);
    });

    testWidgets('plays the start sound', (tester) async {
      await tester.pumpApp(const HomeScreen(), cars: [overdue]);
      final player = ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      ).read(startSoundPlayerProvider) as FakeStartSoundPlayer;

      await tester.tap(find.text('Lo prendí'));
      await tester.pumpAndSettle();

      expect(player.played, [StartSound.engine]);
    });

    testWidgets('the undo snackbar dismisses itself', (tester) async {
      await tester.pumpApp(const HomeScreen(), cars: [overdue]);

      await tester.tap(find.text('Lo prendí'));
      await tester.pumpAndSettle();
      expect(find.text('Deshacer'), findsOneWidget);

      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
      expect(find.text('Deshacer'), findsNothing);
    });

    testWidgets('shows an error when saving fails', (tester) async {
      await tester.pumpApp(
        const HomeScreen(),
        cars: [overdue],
        overrides: [
          carActionsProvider.overrideWithValue(
            CarActions(_FailingRepository(), FixedClock(testNow), () => null),
          ),
        ],
      );

      await tester.tap(find.text('Lo prendí'));
      await tester.pumpAndSettle();

      expect(
        find.text('No se pudo guardar. Inténtalo de nuevo.'),
        findsOneWidget,
      );
    });
  });
}

class _FailingRepository extends Mock implements CarRepository {
  @override
  Future<StartRecord> recordStart(
    String carId, {
    required DateTime at,
    required String by,
  }) => Future.error(const StorageException('offline'));
}
