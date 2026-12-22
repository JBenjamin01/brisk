import 'dart:async';

import 'package:brisk/firebase_options.dart';
import 'package:brisk/src/core/clock.dart';
import 'package:brisk/src/features/cars/data/firestore_car_repository.dart';
import 'package:brisk/src/features/household/data/session_stores.dart';
import 'package:brisk/src/features/maintenance/data/firestore_maintenance_repository.dart';
import 'package:brisk/src/features/maintenance/domain/service_plan.dart';
import 'package:brisk/src/features/reminders/application/reminder_sync.dart';
import 'package:brisk/src/features/reminders/data/local_notification_scheduler.dart';
import 'package:brisk/src/features/reminders/data/notifications_platform.dart';
import 'package:brisk/src/features/reminders/data/reminder_settings_stores.dart';
import 'package:brisk/src/features/reminders/data/snooze_stores.dart';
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

/// Reads the household's cars and maintenance plans once and re-applies the
/// reminder plan.
Future<void> syncRemindersInBackground() async {
  await _ensureFirebase();
  final preferences = await SharedPreferencesAppPreferencesStore().load();
  final sync = ReminderSync(
    scheduler: LocalNotificationScheduler(
      NotificationsPlatform(),
      strings: () => localizationsForLanguage(preferences.language),
    ),
    clock: const SystemClock(),
    snoozes: SharedPreferencesSnoozeStore(),
  );

  final household = await _householdCars();
  if (household == null) {
    await sync.clear();
    return;
  }
  await sync.sync(
    await household.repository.fetchCars(),
    await SharedPreferencesReminderSettingsStore().load(),
    services: await _serviceDues(household.maintenance),
  );
}

/// Maintenance plans due by date; none if the log cannot be read, so car
/// reminders still go out.
Future<List<ServiceDue>> _serviceDues(
  FirestoreMaintenanceRepository maintenance,
) async {
  try {
    return serviceDues(
      await maintenance.fetchPlans(),
      await maintenance.fetchServices(),
      DateTime.now(),
    );
  } on Object catch (error) {
    debugPrint('Maintenance reminders skipped: $error');
    return const [];
  }
}

/// Records a start of [carId] now, outside the app (from a notification).
Future<void> recordStartInBackground(String carId) async {
  await _ensureFirebase();
  final household = await _householdCars();
  if (household == null) return;
  try {
    // Without a connection the start stays in Firestore's local cache and is
    // sent the next time the app or this task runs.
    await household.repository
        .recordStart(carId, at: DateTime.now(), by: household.memberName)
        .timeout(const Duration(seconds: 15));
  } on TimeoutException {
    debugPrint('Start of $carId queued until the device is online.');
  }
}

Future<void> _ensureFirebase() async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
}

/// The cars of this device's household, or `null` when signed out or not in
/// a household.
Future<
  ({
    FirestoreCarRepository repository,
    FirestoreMaintenanceRepository maintenance,
    String memberName,
  })?
>
_householdCars() async {
  final user = await FirebaseAuth.instance.authStateChanges().first;
  final session = await SharedPreferencesSessionStore().load();
  final householdId = session.householdId;
  if (user == null || householdId == null) return null;
  return (
    repository: FirestoreCarRepository(
      FirebaseFirestore.instance,
      householdId: householdId,
      uid: user.uid,
    ),
    maintenance: FirestoreMaintenanceRepository(
      FirebaseFirestore.instance,
      householdId: householdId,
      uid: user.uid,
    ),
    memberName: session.displayName?.trim() ?? '',
  );
}
