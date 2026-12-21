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
  static const _alarmModeKey = 'reminders.alarmMode';
  static const _alarmSoundKey = 'reminders.alarmSound';
  static const _customAlarmUriKey = 'reminders.customAlarmUri';
  static const _customAlarmNameKey = 'reminders.customAlarmName';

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
      customSound: await _custom(_customUriKey, _customNameKey),
      alarmMode: await _prefs.getBool(_alarmModeKey) ?? defaults.alarmMode,
      alarmSound: _byName(
        AlarmSound.values,
        await _prefs.getString(_alarmSoundKey),
        defaults.alarmSound,
      ),
      customAlarm: await _custom(_customAlarmUriKey, _customAlarmNameKey),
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
    await _prefs.setBool(_alarmModeKey, settings.alarmMode);
    await _prefs.setString(_alarmSoundKey, settings.alarmSound.name);
    await _saveCustom(settings.customSound, _customUriKey, _customNameKey);
    await _saveCustom(
      settings.customAlarm,
      _customAlarmUriKey,
      _customAlarmNameKey,
    );
  }

  Future<void> _saveCustom(
    CustomSound? sound,
    String uriKey,
    String nameKey,
  ) async {
    if (sound == null) return;
    await _prefs.setString(uriKey, sound.uri);
    await _prefs.setString(nameKey, sound.name);
  }

  Future<CustomSound?> _custom(String uriKey, String nameKey) async {
    final uri = await _prefs.getString(uriKey);
    final name = await _prefs.getString(nameKey);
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
