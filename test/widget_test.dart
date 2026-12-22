import 'dart:async';

import 'package:brisk/src/app/app.dart';
import 'package:brisk/src/app/router.dart';
import 'package:brisk/src/app/splash.dart';
import 'package:brisk/src/core/firebase/firebase_providers.dart';
import 'package:brisk/src/features/cars/data/car_repository_provider.dart';
import 'package:brisk/src/features/cars/data/in_memory_car_repository.dart';
import 'package:brisk/src/features/household/data/household_providers.dart';
import 'package:brisk/src/features/household/data/in_memory_household_repository.dart';
import 'package:brisk/src/features/household/data/session_stores.dart';
import 'package:brisk/src/features/household/domain/session.dart';
import 'package:brisk/src/features/household/presentation/scan_invite_screen.dart';
import 'package:brisk/src/features/reminders/application/reminder_providers.dart';
import 'package:brisk/src/features/reminders/data/reminder_settings_stores.dart';
import 'package:brisk/src/features/reminders/data/snooze_stores.dart';
import 'package:brisk/src/features/settings/application/app_preferences_providers.dart';
import 'package:brisk/src/features/settings/data/app_preferences_stores.dart';
import 'package:brisk/src/features/settings/domain/app_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_reminders.dart';

void main() {
  late InMemoryCarRepository cars;
  late InMemoryHouseholdBackend backend;
  late InMemorySessionStore store;

  setUp(() {
    cars = InMemoryCarRepository();
    backend = InMemoryHouseholdBackend();
    store = InMemorySessionStore();
  });

  tearDown(() => cars.dispose());

  Future<void> boot(
    WidgetTester tester, {
    Future<String> Function()? signIn,
    bool settle = true,
    Locale? locale = const Locale('es'),
    AppPreferences preferences = AppPreferences.defaults,
    String? scanned,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUidProvider.overrideWith(
            (ref) => (signIn ?? () async => 'uid-me')(),
          ),
          sessionStoreProvider.overrideWithValue(store),
          householdRepositoryProvider.overrideWith(
            (ref) =>
                InMemoryHouseholdRepository(uid: 'uid-me', backend: backend),
          ),
          carRepositoryProvider.overrideWithValue(cars),
          reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
          reminderSettingsStoreProvider.overrideWithValue(
            InMemoryReminderSettingsStore(),
          ),
          appPreferencesStoreProvider.overrideWithValue(
            InMemoryAppPreferencesStore(preferences),
          ),
          notificationPermissionsProvider.overrideWithValue(
            FakeNotificationPermissions(),
          ),
          snoozeStoreProvider.overrideWithValue(InMemorySnoozeStore()),
          inviteScannerProvider.overrideWithValue((context) async => scanned),
        ],
        child: BriskApp(locale: locale),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  testWidgets('a new device lands on onboarding', (tester) async {
    await boot(tester);

    expect(find.text('Bienvenido a Brisk'), findsOneWidget);
    expect(find.text('Todavía no hay autos'), findsNothing);
  });

  testWidgets('the language picked in the app wins over the phone', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('en', 'US');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);

    await boot(tester, locale: null);
    expect(find.text('Welcome to Brisk'), findsOneWidget);

    await tester.tap(find.byTooltip('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();

    expect(find.text('Bienvenido a Brisk'), findsOneWidget);
  });

  testWidgets('applies the stored theme', (tester) async {
    await boot(tester, preferences: const AppPreferences(theme: AppTheme.dark));

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });

  testWidgets('a device already in a household opens home', (tester) async {
    final household = await InMemoryHouseholdRepository(
      uid: 'uid-me',
      backend: backend,
    ).create(name: 'Casa', memberName: 'Ana');
    store = InMemorySessionStore(
      Session(householdId: household.id, displayName: 'Ana'),
    );
    await boot(tester);

    expect(find.text('Todavía no hay autos'), findsOneWidget);
  });

  testWidgets('a device no longer in its household returns to onboarding', (
    tester,
  ) async {
    store = InMemorySessionStore(
      const Session(householdId: 'gone', displayName: 'Ana'),
    );
    await boot(tester);

    expect(find.text('Bienvenido a Brisk'), findsOneWidget);
    expect((await store.load()).isInHousehold, isFalse);
  });

  testWidgets('creating a household stores the session and opens home', (
    tester,
  ) async {
    await boot(tester);

    await tester.enterText(
      find.byKey(const Key('onboarding.memberName')),
      '  Ana   María ',
    );
    await tester.enterText(
      find.byKey(const Key('onboarding.householdName')),
      'Casa',
    );
    await tester.tap(find.text('Crear casa'));
    await tester.pumpAndSettle();

    expect(find.text('Todavía no hay autos'), findsOneWidget);
    final session = await store.load();
    expect(session.isInHousehold, isTrue);
    expect(session.displayName, 'Ana María');
  });

  testWidgets('onboarding validates the fields', (tester) async {
    await boot(tester);

    await tester.tap(find.text('Crear casa'));
    await tester.pumpAndSettle();

    expect(find.text('Escribe tu nombre'), findsOneWidget);
    expect(find.text('Escribe un nombre para la casa'), findsOneWidget);

    await tester.tap(find.text('Unirme'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('onboarding.code')), 'abc');
    await tester.tap(find.text('Unirme a la casa'));
    await tester.pumpAndSettle();

    expect(find.text('El código tiene 8 letras y números'), findsOneWidget);
  });

  testWidgets('joining with an unknown code shows an error', (tester) async {
    await boot(tester);

    await tester.tap(find.text('Unirme'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('onboarding.memberName')),
      'Luis',
    );
    await tester.enterText(
      find.byKey(const Key('onboarding.code')),
      'ABCD-2345',
    );
    await tester.tap(find.text('Unirme a la casa'));
    await tester.pumpAndSettle();

    expect(find.text('Ese código no existe o ya cambió'), findsOneWidget);
    expect((await store.load()).isInHousehold, isFalse);
  });

  testWidgets('joining with a valid code opens home', (tester) async {
    final household = await InMemoryHouseholdRepository(
      uid: 'uid-other',
      backend: backend,
    ).create(name: 'Casa', memberName: 'Ana');
    await boot(tester);

    await tester.tap(find.text('Unirme'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('onboarding.memberName')),
      'Luis',
    );
    await tester.enterText(
      find.byKey(const Key('onboarding.code')),
      household.joinCode.toLowerCase(),
    );
    await tester.tap(find.text('Unirme a la casa'));
    await tester.pumpAndSettle();

    expect(find.text('Todavía no hay autos'), findsOneWidget);
    expect((await store.load()).householdId, household.id);
  });

  testWidgets('scanning an invitation fills in the code', (tester) async {
    await boot(tester, scanned: 'K7P2QX9M');

    await tester.tap(find.text('Unirme'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding.scan')));
    await tester.pumpAndSettle();

    expect(find.text('K7P2-QX9M'), findsOneWidget);
  });

  testWidgets('cancelling the scan leaves the code empty', (tester) async {
    await boot(tester);

    await tester.tap(find.text('Unirme'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding.scan')));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const Key('onboarding.code')),
              matching: find.byType(TextField),
            ),
          )
          .controller!
          .text,
      isEmpty,
    );
  });

  group('invitation links', () {
    Future<void> open(WidgetTester tester, String location) async {
      ProviderScope.containerOf(tester.element(find.byType(BriskApp)))
          .read(routerProvider)
          .go(location);
      await tester.pumpAndSettle();
    }

    testWidgets('open the join form with the code filled in', (tester) async {
      await boot(tester);

      await open(tester, '/join/K7P2QX9M');

      expect(find.text('Unirme a la casa'), findsOneWidget);
      expect(find.text('K7P2-QX9M'), findsOneWidget);
    });

    testWidgets('join the household once a name is typed', (tester) async {
      final household = await InMemoryHouseholdRepository(
        uid: 'uid-other',
        backend: backend,
      ).create(name: 'Casa', memberName: 'Ana');
      await boot(tester);
      await open(tester, '/join/${household.joinCode}');

      await tester.enterText(
        find.byKey(const Key('onboarding.memberName')),
        'Luis',
      );
      await tester.tap(find.text('Unirme a la casa'));
      await tester.pumpAndSettle();

      expect((await store.load()).householdId, household.id);
    });

    testWidgets('show the current household when already in one', (
      tester,
    ) async {
      final household = await InMemoryHouseholdRepository(
        uid: 'uid-me',
        backend: backend,
      ).create(name: 'Casa Sur', memberName: 'Ana');
      store = InMemorySessionStore(
        Session(householdId: household.id, displayName: 'Ana'),
      );
      await boot(tester);

      await open(tester, '/join/K7P2QX9M');

      expect(find.text('Tu casa'), findsWidgets);
      expect(find.text('Casa Sur'), findsOneWidget);
    });
  });

  testWidgets('shows the splash while signing in', (tester) async {
    final signIn = Completer<String>();
    await boot(tester, signIn: () => signIn.future, settle: false);
    await tester.pump();

    expect(find.byType(BriskSplash), findsOneWidget);

    signIn.complete('uid-me');
    await tester.pumpAndSettle();

    expect(find.byType(BriskSplash), findsNothing);
    expect(find.text('Bienvenido a Brisk'), findsOneWidget);
  });

  testWidgets('a failed sign-in can be retried', (tester) async {
    var attempts = 0;
    await boot(
      tester,
      signIn: () async {
        attempts++;
        if (attempts == 1) throw Exception('offline');
        return 'uid-me';
      },
    );

    expect(find.text('Reintentar'), findsOneWidget);

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Bienvenido a Brisk'), findsOneWidget);
  });
}
