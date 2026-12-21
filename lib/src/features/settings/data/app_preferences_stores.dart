import 'package:brisk/src/features/settings/domain/app_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [AppPreferencesStore] backed by Android shared preferences.
final class SharedPreferencesAppPreferencesStore
    implements AppPreferencesStore {
  new([SharedPreferencesAsync? preferences])
    : _prefs = preferences ?? SharedPreferencesAsync();

  static const _languageKey = 'app.language';
  static const _themeKey = 'app.theme';
  static const _startSoundKey = 'app.startSound';
  static const _customStartPathKey = 'app.customStartSoundPath';
  static const _customStartNameKey = 'app.customStartSoundName';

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
      startSound: _byName(
        StartSound.values,
        await _prefs.getString(_startSoundKey),
        defaults.startSound,
      ),
      customStartSound: await _customStartSound(),
    );
  }

  Future<CustomStartSound?> _customStartSound() async {
    final path = await _prefs.getString(_customStartPathKey);
    final name = await _prefs.getString(_customStartNameKey);
    if (path == null || name == null) return null;
    return CustomStartSound(path: path, name: name);
  }

  @override
  Future<void> save(AppPreferences preferences) async {
    await _prefs.setString(_languageKey, preferences.language.name);
    await _prefs.setString(_themeKey, preferences.theme.name);
    await _prefs.setString(_startSoundKey, preferences.startSound.name);
    final custom = preferences.customStartSound;
    if (custom == null) {
      await _prefs.remove(_customStartPathKey);
      await _prefs.remove(_customStartNameKey);
    } else {
      await _prefs.setString(_customStartPathKey, custom.path);
      await _prefs.setString(_customStartNameKey, custom.name);
    }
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
