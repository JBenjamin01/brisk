import 'dart:async';

import 'package:brisk/src/features/reminders/data/reminder_worker.dart';
import 'package:brisk/src/features/reminders/data/snooze_stores.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Buttons shown on reminder notifications. Their payload is the car id.
abstract final class NotificationActions {
  /// Records a start of the car without opening the app.
  static const started = 'brisk.started';

  /// Reminds about the car again after [snoozeFor].
  static const snooze = 'brisk.snooze';

  static const snoozeFor = Duration(hours: 1);
}

/// Runs a notification button in a background isolate (the app may be
/// closed), then re-applies the reminder plan.
@pragma('vm:entry-point')
Future<void> onNotificationAction(NotificationResponse response) async {
  final carId = response.payload;
  final action = response.actionId;
  if (carId == null || carId.isEmpty) return;
  if (action != NotificationActions.started &&
      action != NotificationActions.snooze) {
    return;
  }

  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (action == NotificationActions.started) {
      await recordStartInBackground(carId);
    } else {
      await SharedPreferencesSnoozeStore().snooze(
        carId,
        DateTime.now().add(NotificationActions.snoozeFor),
      );
    }
    await syncRemindersInBackground();
  } on Object catch (error) {
    debugPrint('Notification action $action failed: $error');
  }
}
