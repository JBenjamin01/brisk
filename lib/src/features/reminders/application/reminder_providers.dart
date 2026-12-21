import 'dart:async';

import 'package:brisk/src/core/providers.dart';
import 'package:brisk/src/features/cars/presentation/cars_providers.dart';
import 'package:brisk/src/features/household/application/session_controller.dart';
import 'package:brisk/src/features/reminders/application/reminder_sync.dart';
import 'package:brisk/src/features/reminders/data/local_notification_scheduler.dart';
import 'package:brisk/src/features/reminders/data/notifications_platform.dart';
import 'package:brisk/src/features/reminders/domain/reminder_scheduler.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final notificationsPlatformProvider = Provider<NotificationsPlatform>(
  (ref) => NotificationsPlatform(),
);

final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => LocalNotificationScheduler(ref.watch(notificationsPlatformProvider)),
);

final notificationPermissionsProvider = Provider<NotificationPermissions>(
  (ref) =>
      AndroidNotificationPermissions(ref.watch(notificationsPlatformProvider)),
);

/// Reminder preferences of this device.
final reminderSettingsProvider = Provider<ReminderSettings>(
  (ref) => ReminderSettings.defaults,
);

final reminderSyncProvider = Provider<ReminderSync>(
  (ref) => ReminderSync(
    scheduler: ref.watch(reminderSchedulerProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Keeps scheduled notifications in step with the household's cars while the
/// app runs. Listen to it once from the app root.
final reminderAutoSyncProvider = Provider<void>((ref) {
  final sync = ref.watch(reminderSyncProvider);
  final settings = ref.watch(reminderSettingsProvider);

  void run(Future<void> Function() action) => unawaited(
    action().catchError((Object error) {
      debugPrint('Reminder sync failed: $error');
    }),
  );

  if (ref.watch(currentHouseholdIdProvider) == null) {
    run(sync.clear);
    return;
  }
  ref.listen(carsProvider, (_, next) {
    if (next case AsyncData(:final value)) {
      run(() => sync.sync(value, settings));
    }
  }, fireImmediately: true);
});
