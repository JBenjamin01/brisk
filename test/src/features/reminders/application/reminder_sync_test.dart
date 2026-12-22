import 'package:brisk/src/core/clock.dart';
import 'package:brisk/src/core/firebase/firebase_providers.dart';
import 'package:brisk/src/core/providers.dart';
import 'package:brisk/src/features/cars/data/car_repository_provider.dart';
import 'package:brisk/src/features/cars/data/in_memory_car_repository.dart';
import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/household/application/session_controller.dart';
import 'package:brisk/src/features/household/data/household_providers.dart';
import 'package:brisk/src/features/household/data/session_stores.dart';
import 'package:brisk/src/features/household/domain/session.dart';
import 'package:brisk/src/features/maintenance/application/maintenance_providers.dart';
import 'package:brisk/src/features/maintenance/data/in_memory_maintenance_repository.dart';
import 'package:brisk/src/features/maintenance/domain/service_plan.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:brisk/src/features/reminders/application/reminder_providers.dart';
import 'package:brisk/src/features/reminders/application/reminder_sync.dart';
import 'package:brisk/src/features/reminders/data/reminder_settings_stores.dart';
import 'package:brisk/src/features/reminders/data/snooze_stores.dart';
import 'package:brisk/src/features/reminders/domain/planned_reminder.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';
import 'package:brisk/src/features/settings/application/app_preferences_providers.dart';
import 'package:brisk/src/features/settings/data/app_preferences_stores.dart';
import 'package:brisk/src/features/settings/domain/app_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_reminders.dart';

void main() {
  // 07:00, before the default 08:00 reminder time.
  final now = DateTime(2026, 6, 10, 7);
  final dueToday = Car(
    id: 'c1',
    name: 'Camioneta',
    intervalDays: 3,
    lastStartedAt: DateTime(2026, 6, 7, 12),
  );

  group('ReminderSync', () {
    late FakeReminderScheduler scheduler;
    late ReminderSync sync;

    setUp(() {
      scheduler = FakeReminderScheduler();
      sync = ReminderSync(
        scheduler: scheduler,
        clock: FixedClock(now),
        snoozes: InMemorySnoozeStore(),
      );
    });

    test('applies the plan for the cars at the current time', () async {
      await sync.sync([dueToday], ReminderSettings.defaults);

      expect(scheduler.last!.first.fireAt, DateTime(2026, 6, 10, 8));
      expect(scheduler.last, hasLength(4));
    });

    test('clear applies an empty plan', () async {
      await sync.clear();

      expect(scheduler.last, isEmpty);
    });
  });

  group('reminderAutoSyncProvider', () {
    late FakeReminderScheduler scheduler;
    late InMemoryCarRepository cars;
    late ProviderContainer container;
    late InMemoryReminderSettingsStore settingsStore;
    late InMemorySnoozeStore snoozes;
    late InMemoryMaintenanceRepository maintenance;

    setUp(() async {
      maintenance = InMemoryMaintenanceRepository(
        seed: [
          ServiceRecord(
            id: 'oil',
            carId: 'c1',
            kind: ServiceKind.oil,
            doneAt: DateTime(2026, 3, 12, 18),
            by: 'Ana',
          ),
        ],
      );
      scheduler = FakeReminderScheduler();
      settingsStore = InMemoryReminderSettingsStore();
      snoozes = InMemorySnoozeStore();
      cars = InMemoryCarRepository(seed: [dueToday]);
      container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(FixedClock(now)),
          currentUidProvider.overrideWith((ref) async => 'uid-me'),
          sessionStoreProvider.overrideWithValue(
            InMemorySessionStore(
              const Session(householdId: 'house-1', displayName: 'Ana'),
            ),
          ),
          carRepositoryProvider.overrideWithValue(cars),
          reminderSchedulerProvider.overrideWithValue(scheduler),
          reminderSettingsStoreProvider.overrideWithValue(settingsStore),
          appPreferencesStoreProvider.overrideWithValue(
            InMemoryAppPreferencesStore(),
          ),
          snoozeStoreProvider.overrideWithValue(snoozes),
          maintenanceRepositoryProvider.overrideWithValue(maintenance),
        ],
      );
      addTearDown(container.dispose);
      addTearDown(maintenance.dispose);
      addTearDown(cars.dispose);
      await container.read(sessionProvider.future);
      container.listen(reminderAutoSyncProvider, (_, _) {});
      await pumpEventQueue();
    });

    test('schedules reminders for the current cars', () {
      expect(scheduler.last!.map((r) => r.carId).toSet(), {'c1'});
    });

    test('reschedules when a car is started', () async {
      await cars.recordStart('c1', at: now, by: 'Ana');
      await pumpEventQueue();

      expect(scheduler.last!.first.fireAt, DateTime(2026, 6, 13, 8));
    });

    test('includes snoozed reminders', () async {
      await snoozes.snooze('c1', now.add(const Duration(hours: 1)));
      container.invalidate(reminderAutoSyncProvider);
      await pumpEventQueue();

      expect(
        scheduler.last!.map((r) => r.fireAt),
        contains(DateTime(2026, 6, 10, 8)),
      );
    });

    test('re-applies the plan when the language changes', () async {
      final before = scheduler.plans.length;
      await container
          .read(appPreferencesProvider.notifier)
          .setLanguage(AppLanguage.english);
      await pumpEventQueue();

      expect(scheduler.plans.length, before + 1);
    });

    test('follows changes to the reminder settings', () async {
      await container
          .read(reminderSettingsProvider.notifier)
          .save(const ReminderSettings(hour: 18, minute: 15));
      await pumpEventQueue();

      expect(scheduler.last!.first.fireAt, DateTime(2026, 6, 10, 18, 15));
      expect(settingsStore.settings.hour, 18);

      await container
          .read(reminderSettingsProvider.notifier)
          .save(const ReminderSettings(enabled: false));
      await pumpEventQueue();

      expect(scheduler.last, isEmpty);
    });

    test('cancels everything after leaving the household', () async {
      await container.read(sessionProvider.notifier).clear();
      await pumpEventQueue();

      expect(scheduler.last, isEmpty);
    });

    test('passes the settings to the scheduler', () async {
      const settings = ReminderSettings(vibration: ReminderVibration.long);
      await container.read(reminderSettingsProvider.notifier).save(settings);
      await pumpEventQueue();

      expect(scheduler.settings.last, settings);
    });

    test('includes maintenance plans that come due by date', () async {
      expect(
        scheduler.last!.where((r) => r.kind == ReminderKind.service),
        isEmpty,
      );

      await maintenance.savePlan(
        const ServicePlan(carId: 'c1', kind: ServiceKind.oil, everyMonths: 6),
      );
      await pumpEventQueue();

      final service = scheduler.last!.where(
        (r) => r.kind == ReminderKind.service,
      );
      expect(service.single.fireAt, DateTime(2026, 9, 12, 8));
      expect(service.single.service, ServiceKind.oil);
    });
  });
}
