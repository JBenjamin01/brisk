import 'package:brisk/src/features/reminders/domain/planned_reminder.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';

/// Makes the device's scheduled notifications match a plan.
abstract interface class ReminderScheduler {
  /// Schedules every reminder in [plan] and cancels any other pending one.
  /// Applying the same plan twice has no further effect.
  ///
  /// [settings] decide how the notifications feel (sound, vibration, alarm).
  Future<void> apply(List<PlannedReminder> plan, ReminderSettings settings);

  /// Shows a sample reminder right away, as [settings] would make it feel;
  /// [alarm] rings it like a due reminder in alarm mode.
  Future<void> preview(ReminderSettings settings, {bool alarm = false});
}

/// What the device currently lets Brisk do.
typedef NotificationAccess = ({bool notifications, bool exactAlarms});

/// Whether to ask for, and how to request, the notification permission.
abstract interface class NotificationPermissions {
  /// `true` when the user has not been asked yet and notifications are off.
  Future<bool> shouldAsk();

  /// Shows the system prompt (Android 13+) and remembers that it was shown.
  Future<void> request();

  /// Remembers that the user declined our explanation, without prompting.
  Future<void> dismiss();

  Future<NotificationAccess> access();

  /// Opens the system page where the user can allow exact alarms.
  Future<void> requestExactAlarms();

  /// Opens the system notification settings of the app.
  Future<void> openNotificationSettings();
}
