import 'package:brisk/src/features/reminders/data/reminder_settings_stores.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  test('defaults to enabled at 08:00 when nothing is stored', () async {
    expect(
      await SharedPreferencesReminderSettingsStore().load(),
      ReminderSettings.defaults,
    );
  });

  test('round-trips saved settings', () async {
    const settings = ReminderSettings(
      enabled: false,
      hour: 21,
      minute: 45,
      dayBefore: true,
      vibration: ReminderVibration.insistent,
      sound: ReminderSound.custom,
      customSound: CustomSound(uri: 'content://media/1', name: 'Bocina'),
      alarmMode: true,
      alarmSound: AlarmSound.custom,
      customAlarm: CustomSound(uri: 'content://media/2', name: 'Sirena'),
    );
    await SharedPreferencesReminderSettingsStore().save(settings);

    expect(await SharedPreferencesReminderSettingsStore().load(), settings);
  });

  test('ignores an unknown vibration', () async {
    await SharedPreferencesAsync().setString('reminders.vibration', 'disco');

    final loaded = await SharedPreferencesReminderSettingsStore().load();
    expect(loaded.vibration, ReminderVibration.system);
  });

  test('ignores an invalid stored time', () async {
    final prefs = SharedPreferencesAsync();
    await prefs.setInt('reminders.hour', 31);
    await prefs.setInt('reminders.minute', 10);

    final loaded = await SharedPreferencesReminderSettingsStore().load();
    expect((loaded.hour, loaded.minute), (8, 0));
  });
}
