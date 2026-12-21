import 'package:brisk/src/features/settings/domain/app_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [AppPreferencesStore] backed by Android shared preferences.
final class SharedPreferencesAppPreferencesStore
    implements AppPreferencesStore {
  new([SharedPreferencesAsync? preferences])
    : _prefs = preferences ?? SharedPreferencesAsync();

  static const _languageKey = 'app.language';
  static const _themeKey = 'app.theme';

  final SharedPreferencesAsync _prefs;

  @override
  Future<AppPreferences> load() async {
    const defaults = AppPreferences.defaults;
    return AppPreferences(
      language: _byName(
        AppLanguage.values,
        await _prefs.getString(_languageKey),
        defaults.language,
      ),
      theme: _byName(
        AppTheme.values,
        await _prefs.getString(_themeKey),
        defaults.theme,
      ),
    );
  }

  @override
  Future<void> save(AppPreferences preferences) async {
    await _prefs.setString(_languageKey, preferences.language.name);
    await _prefs.setString(_themeKey, preferences.theme.name);
  }

  static T _byName<T extends Enum>(List<T> values, String? name, T fallback) =>
      values.where((value) => value.name == name).firstOrNull ?? fallback;
}

/// [AppPreferencesStore] kept in memory. Used in tests.
final class InMemoryAppPreferencesStore implements AppPreferencesStore {
  new([this.preferences = AppPreferences.defaults]);

  AppPreferences preferences;

  @override
  Future<AppPreferences> load() async => preferences;

  @override
  Future<void> save(AppPreferences preferences) async =>
      this.preferences = preferences;
}
