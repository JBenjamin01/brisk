import 'package:brisk/src/features/settings/data/app_preferences_stores.dart';
import 'package:brisk/src/features/settings/domain/app_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  test('follows the phone when nothing is stored', () async {
    expect(
      await SharedPreferencesAppPreferencesStore().load(),
      AppPreferences.defaults,
    );
  });

  test('round-trips saved preferences', () async {
    const preferences = AppPreferences(
      language: AppLanguage.english,
      theme: AppTheme.dark,
      startSound: StartSound.custom,
      customStartSound: CustomStartSound(
        path: '/data/start/v8.mp3',
        name: 'v8',
      ),
    );
    await SharedPreferencesAppPreferencesStore().save(preferences);

    expect(await SharedPreferencesAppPreferencesStore().load(), preferences);
  });

  test('ignores unknown stored values', () async {
    final prefs = SharedPreferencesAsync();
    await prefs.setString('app.language', 'klingon');
    await prefs.setString('app.theme', 'sepia');

    expect(
      await SharedPreferencesAppPreferencesStore().load(),
      AppPreferences.defaults,
    );
  });
}
