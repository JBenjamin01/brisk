import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';

/// Device-local persistence of [ReminderSettings].
abstract interface class ReminderSettingsStore {
  Future<ReminderSettings> load();

  Future<void> save(ReminderSettings settings);
}
