import 'package:brisk/firebase_options.dart';
import 'package:brisk/src/core/clock.dart';
import 'package:brisk/src/features/cars/data/firestore_car_repository.dart';
import 'package:brisk/src/features/household/data/session_stores.dart';
import 'package:brisk/src/features/reminders/application/reminder_sync.dart';
import 'package:brisk/src/features/reminders/data/local_notification_scheduler.dart';
import 'package:brisk/src/features/reminders/data/notifications_platform.dart';
import 'package:brisk/src/features/reminders/data/reminder_settings_stores.dart';
import 'package:brisk/src/features/settings/application/app_preferences_providers.dart';
import 'package:brisk/src/features/settings/data/app_preferences_stores.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

/// Unique name of the periodic background task.
const reminderTaskName = 'brisk.syncReminders';

/// Registers the periodic task that refreshes reminders while the app is
/// closed, so a car started on another phone stops being reminded here.
Future<void> scheduleBackgroundReminderSync() async {
  await Workmanager().initialize(reminderCallbackDispatcher);
  await Workmanager().registerPeriodicTask(
    reminderTaskName,
    reminderTaskName,
    frequency: const Duration(hours: 2),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}

/// Entry point of the background isolate started by WorkManager.
@pragma('vm:entry-point')
void reminderCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      await syncRemindersInBackground();
      return true;
    } on Object catch (error) {
      debugPrint('Background reminder sync failed: $error');
      // Lets WorkManager retry with backoff.
      return false;
    }
  });
}

/// Reads the household's cars once and re-applies the reminder plan.
Future<void> syncRemindersInBackground() async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  final preferences = await SharedPreferencesAppPreferencesStore().load();
  final sync = ReminderSync(
    scheduler: LocalNotificationScheduler(
      NotificationsPlatform(),
      strings: () => localizationsForLanguage(preferences.language),
    ),
    clock: const SystemClock(),
  );

  final user = await FirebaseAuth.instance.authStateChanges().first;
  final session = await SharedPreferencesSessionStore().load();
  final householdId = session.householdId;
  if (user == null || householdId == null) {
    await sync.clear();
    return;
  }

  final cars = await FirestoreCarRepository(
    FirebaseFirestore.instance,
    householdId: householdId,
    uid: user.uid,
  ).fetchCars();
  await sync.sync(cars, await SharedPreferencesReminderSettingsStore().load());
}
