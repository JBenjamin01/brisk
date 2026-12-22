import 'dart:async';

import 'package:brisk/src/core/providers.dart';
import 'package:brisk/src/features/cars/presentation/cars_providers.dart';
import 'package:brisk/src/features/household/application/session_controller.dart';
import 'package:brisk/src/features/maintenance/application/maintenance_providers.dart';
import 'package:brisk/src/features/maintenance/domain/service_plan.dart';
import 'package:brisk/src/features/reminders/application/reminder_sync.dart';
import 'package:brisk/src/features/reminders/data/local_notification_scheduler.dart';
import 'package:brisk/src/features/reminders/data/notifications_platform.dart';
import 'package:brisk/src/features/reminders/data/platform_sound_importer.dart';
import 'package:brisk/src/features/reminders/data/reminder_settings_stores.dart';
import 'package:brisk/src/features/reminders/data/snooze_stores.dart';
import 'package:brisk/src/features/reminders/domain/reminder_scheduler.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings_store.dart';
import 'package:brisk/src/features/reminders/domain/snooze_store.dart';
import 'package:brisk/src/features/reminders/domain/sound_importer.dart';
import 'package:brisk/src/features/settings/application/app_preferences_providers.dart';
import 'package:brisk/src/features/settings/domain/app_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final notificationsPlatformProvider = Provider<NotificationsPlatform>(
  (ref) => NotificationsPlatform(),
);

final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => LocalNotificationScheduler(
    ref.watch(notificationsPlatformProvider),
    strings: () => localizationsForLanguage(
      ref.read(appPreferencesProvider).value?.language ?? AppLanguage.system,
    ),
  ),
);

final notificationPermissionsProvider = Provider<NotificationPermissions>(
  (ref) =>
      AndroidNotificationPermissions(ref.watch(notificationsPlatformProvider)),
);

final reminderSettingsStoreProvider = Provider<ReminderSettingsStore>(
  (ref) => SharedPreferencesReminderSettingsStore(),
);

/// Reminder preferences of this device.
final class ReminderSettingsController extends AsyncNotifier<ReminderSettings> {
  @override
  Future<ReminderSettings> build() =>
      ref.watch(reminderSettingsStoreProvider).load();

  Future<void> save(ReminderSettings settings) async {
    await ref.read(reminderSettingsStoreProvider).save(settings);
    state = AsyncData(settings);
  }
}

final reminderSettingsProvider =
    AsyncNotifierProvider<ReminderSettingsController, ReminderSettings>(
      ReminderSettingsController.new,
    );

/// Current notification permissions; invalidate it when the user returns
/// from the system settings.
final notificationAccessProvider = FutureProvider<NotificationAccess>(
  (ref) => ref.watch(notificationPermissionsProvider).access(),
);

final reminderSyncProvider = Provider<ReminderSync>(
  (ref) => ReminderSync(
    scheduler: ref.watch(reminderSchedulerProvider),
    clock: ref.watch(clockProvider),
    snoozes: ref.watch(snoozeStoreProvider),
  ),
);

final soundImporterProvider = Provider<SoundImporter>(
  (ref) => const PlatformSoundImporter(),
);

final snoozeStoreProvider = Provider<SnoozeStore>(
  (ref) => SharedPreferencesSnoozeStore(),
);

/// Maintenance plans that come due by date, for the reminders. A log that
/// cannot be read (e.g. offline before the first sync) counts as no plans,
/// so car reminders keep working; `null` while still loading.
final serviceDuesProvider = Provider<List<ServiceDue>?>((ref) {
  final plans = ref.watch(servicePlansProvider);
  final services = ref.watch(servicesProvider);
  if (plans.isLoading || services.isLoading) return null;
  // Due dates only depend on the log, not on the current time.
  return serviceDues(
    plans.value ?? const [],
    services.value ?? const [],
    ref.watch(clockProvider).now(),
  );
});

/// Keeps scheduled notifications in step with the household's cars and
/// maintenance plans while the app runs. Listen to it once from the app root.
final reminderAutoSyncProvider = Provider<void>((ref) {
  final sync = ref.watch(reminderSyncProvider);
  // Wait for the stored settings; the provider runs again once loaded.
  final settings = ref.watch(reminderSettingsProvider).value;
  if (settings == null) return;
  // Notification text follows the chosen language: re-apply when it changes.
  final language = ref.watch(
    appPreferencesProvider.select(
      (preferences) => preferences.isLoading
          ? null
          : preferences.value?.language ?? AppLanguage.system,
    ),
  );
  if (language == null) return;

  void run(Future<void> Function() action) => unawaited(
    action().catchError((Object error) {
      debugPrint('Reminder sync failed: $error');
    }),
  );

  if (ref.watch(currentHouseholdIdProvider) == null) {
    run(sync.clear);
    return;
  }
  final dues = ref.watch(serviceDuesProvider);
  if (dues == null) return;
  ref.listen(carsProvider, (_, next) {
    if (next case AsyncData(:final value)) {
      run(() => sync.sync(value, settings, services: dues));
    }
  }, fireImmediately: true);
});
