import 'package:brisk/src/features/settings/application/app_preferences_providers.dart';
import 'package:brisk/src/features/settings/data/app_preferences_stores.dart';
import 'package:brisk/src/features/settings/domain/app_preferences.dart';
import 'package:brisk/src/features/settings/presentation/settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_start_sound.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  late InMemoryAppPreferencesStore store;

  setUp(() => store = InMemoryAppPreferencesStore());

  Future<void> pumpSettings(WidgetTester tester) async {
    await tester.pumpApp(
      const SettingsScreen(),
      overrides: [appPreferencesStoreProvider.overrideWithValue(store)],
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the current language and theme', (tester) async {
    await pumpSettings(tester);

    expect(find.text('Idioma del celular'), findsOneWidget);
    expect(find.text('Igual que el celular'), findsOneWidget);
  });

  testWidgets('picks a language', (tester) async {
    await pumpSettings(tester);

    await tester.tap(find.text('Idioma'));
    await tester.pumpAndSettle();
    expect(find.text('Español'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(store.preferences.language, AppLanguage.english);
    expect(find.text('English'), findsOneWidget);
  });

  testWidgets('picks a theme', (tester) async {
    await pumpSettings(tester);

    await tester.tap(find.text('Tema'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oscuro'));
    await tester.pumpAndSettle();

    expect(store.preferences.theme, AppTheme.dark);
    expect(find.text('Oscuro'), findsOneWidget);
  });

  group('start sound', () {
    ProviderContainer container(WidgetTester tester) =>
        ProviderScope.containerOf(tester.element(find.byType(SettingsScreen)));

    Future<void> open(WidgetTester tester) async {
      await tester.tap(find.text('Sonido al prender'));
      await tester.pumpAndSettle();
    }

    testWidgets('defaults to the engine', (tester) async {
      await pumpSettings(tester);

      expect(find.text('Motor'), findsOneWidget);
    });

    testWidgets('turning it off is saved and plays nothing', (tester) async {
      await pumpSettings(tester);
      final player = container(
        tester,
      ).read(startSoundPlayerProvider) as FakeStartSoundPlayer;

      await open(tester);
      await tester.tap(find.text('Sin sonido'));
      await tester.pumpAndSettle();

      expect(store.preferences.startSound, StartSound.off);
      expect(player.played, isEmpty);
    });

    testWidgets('picking a file saves it and plays a sample', (tester) async {
      await pumpSettings(tester);
      final importer =
          container(tester).read(startSoundImporterProvider)
                as FakeStartSoundImporter
            ..result = const CustomStartSound(path: '/s/v8.mp3', name: 'V8');
      final player = container(
        tester,
      ).read(startSoundPlayerProvider) as FakeStartSoundPlayer;

      await open(tester);
      await tester.tap(find.text('Desde mis archivos…'));
      await tester.pumpAndSettle();

      expect(importer.imports, 1);
      expect(store.preferences.startSound, StartSound.custom);
      expect(store.preferences.customStartSound?.name, 'V8');
      expect(player.played, [StartSound.custom]);
      expect(find.text('V8'), findsOneWidget);
    });

    testWidgets('a failed import keeps the current sound', (tester) async {
      await pumpSettings(tester);
      (container(tester).read(
        startSoundImporterProvider,
      ) as FakeStartSoundImporter).error = Exception(
        'copy failed',
      );

      await open(tester);
      await tester.tap(find.text('Desde mis archivos…'));
      await tester.pumpAndSettle();

      expect(store.preferences.startSound, StartSound.engine);
      expect(find.text('No se pudo usar ese archivo.'), findsOneWidget);
    });
  });
}
