import 'package:brisk/src/features/settings/application/app_preferences_providers.dart';
import 'package:brisk/src/features/settings/data/app_preferences_stores.dart';
import 'package:brisk/src/features/settings/domain/app_preferences.dart';
import 'package:brisk/src/features/settings/presentation/settings_screen.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
