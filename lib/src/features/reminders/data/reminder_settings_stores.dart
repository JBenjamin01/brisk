import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [ReminderSettingsStore] backed by Android shared preferences.
final class SharedPreferencesReminderSettingsStore
    implements ReminderSettingsStore {
  new([SharedPreferencesAsync? preferences])
    : _prefs = preferences ?? SharedPreferencesAsync();

  static const _enabledKey = 'reminders.enabled';
  static const _hourKey = 'reminders.hour';
  static const _minuteKey = 'reminders.minute';
  static const _dayBeforeKey = 'reminders.dayBefore';
  static const _vibrationKey = 'reminders.vibration';
  static const _soundKey = 'reminders.sound';
  static const _customUriKey = 'reminders.customSoundUri';
  static const _customNameKey = 'reminders.customSoundName';

  final SharedPreferencesAsync _prefs;

  @override
  Future<ReminderSettings> load() async {
    const defaults = ReminderSettings.defaults;
    final hour = await _prefs.getInt(_hourKey);
    final minute = await _prefs.getInt(_minuteKey);
    final validTime =
        hour != null &&
        minute != null &&
        hour >= 0 &&
        hour < 24 &&
        minute >= 0 &&
        minute < 60;
    return ReminderSettings(
      enabled: await _prefs.getBool(_enabledKey) ?? defaults.enabled,
      hour: validTime ? hour : defaults.hour,
      minute: validTime ? minute : defaults.minute,
      dayBefore: await _prefs.getBool(_dayBeforeKey) ?? defaults.dayBefore,
      vibration: _byName(
        ReminderVibration.values,
        await _prefs.getString(_vibrationKey),
        defaults.vibration,
      ),
      sound: _byName(
        ReminderSound.values,
        await _prefs.getString(_soundKey),
        defaults.sound,
      ),
      customSound: await _customSound(),
    );
  }

  @override
  Future<void> save(ReminderSettings settings) async {
    await _prefs.setBool(_enabledKey, settings.enabled);
    await _prefs.setInt(_hourKey, settings.hour);
    await _prefs.setInt(_minuteKey, settings.minute);
    await _prefs.setBool(_dayBeforeKey, settings.dayBefore);
    await _prefs.setString(_vibrationKey, settings.vibration.name);
    await _prefs.setString(_soundKey, settings.sound.name);
    final custom = settings.customSound;
    if (custom != null) {
      await _prefs.setString(_customUriKey, custom.uri);
      await _prefs.setString(_customNameKey, custom.name);
    }
  }

  Future<CustomSound?> _customSound() async {
    final uri = await _prefs.getString(_customUriKey);
    final name = await _prefs.getString(_customNameKey);
    if (uri == null || name == null) return null;
    return CustomSound(uri: uri, name: name);
  }

  static T _byName<T extends Enum>(List<T> values, String? name, T fallback) =>
      values.where((value) => value.name == name).firstOrNull ?? fallback;
}

/// [ReminderSettingsStore] kept in memory. Used in tests.
final class InMemoryReminderSettingsStore implements ReminderSettingsStore {
  new([this.settings = ReminderSettings.defaults]);

  ReminderSettings settings;

  @override
  Future<ReminderSettings> load() async => settings;

  @override
  Future<void> save(ReminderSettings settings) async =>
      this.settings = settings;
}
