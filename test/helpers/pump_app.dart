import 'package:brisk/src/app/theme.dart';
import 'package:brisk/src/core/clock.dart';
import 'package:brisk/src/core/providers.dart';
import 'package:brisk/src/features/cars/data/car_repository_provider.dart';
import 'package:brisk/src/features/cars/data/in_memory_car_repository.dart';
import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/household/application/photo_providers.dart';
import 'package:brisk/src/features/household/data/household_providers.dart';
import 'package:brisk/src/features/household/data/in_memory_photo_repository.dart';
import 'package:brisk/src/features/household/data/session_stores.dart';
import 'package:brisk/src/features/household/domain/session.dart';
import 'package:brisk/src/features/maintenance/application/maintenance_providers.dart';
import 'package:brisk/src/features/maintenance/data/in_memory_maintenance_repository.dart';
import 'package:brisk/src/features/reminders/application/reminder_providers.dart';
import 'package:brisk/src/features/reminders/data/reminder_settings_stores.dart';
import 'package:brisk/src/features/reminders/data/snooze_stores.dart';
import 'package:brisk/src/features/settings/application/app_preferences_providers.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_photos.dart';
import 'fake_reminders.dart';
import 'fake_start_sound.dart';

/// Default "now" for widget tests: Wednesday 10 June 2026, 14:00.
final testNow = DateTime(2026, 6, 10, 14);

/// Session of the device in widget tests: already inside a household.
const testSession = Session(householdId: 'house-1', displayName: 'Ana');

extension PumpApp on WidgetTester {
  /// Pumps [widget] inside a localized, themed app with fake dependencies.
  ///
  /// Returns the repository so tests can assert on or mutate data.
  Future<InMemoryCarRepository> pumpApp(
    Widget widget, {
    List<Car> cars = const [],
    Clock? clock,
    Locale locale = const Locale('es'),
    List<Override> overrides = const [],
    FakeNotificationPermissions? permissions,
    InMemoryMaintenanceRepository? maintenance,
  }) async {
    final repository = InMemoryCarRepository(seed: cars);
    addTearDown(repository.dispose);
    final services = maintenance ?? InMemoryMaintenanceRepository();
    addTearDown(services.dispose);

    await pumpWidget(
      ProviderScope(
        overrides: [
          carRepositoryProvider.overrideWithValue(repository),
          clockProvider.overrideWithValue(clock ?? FixedClock(testNow)),
          sessionStoreProvider.overrideWithValue(
            InMemorySessionStore(testSession),
          ),
          reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
          reminderSettingsStoreProvider.overrideWithValue(
            InMemoryReminderSettingsStore(),
          ),
          notificationPermissionsProvider.overrideWithValue(
            permissions ?? FakeNotificationPermissions(),
          ),
          snoozeStoreProvider.overrideWithValue(InMemorySnoozeStore()),
          startSoundPlayerProvider.overrideWithValue(FakeStartSoundPlayer()),
          photoRepositoryProvider.overrideWithValue(InMemoryPhotoRepository()),
          photoPickerProvider.overrideWithValue(FakePhotoPicker()),
          maintenanceRepositoryProvider.overrideWithValue(services),
          startSoundImporterProvider.overrideWithValue(
            FakeStartSoundImporter(),
          ),
          ...overrides,
        ],
        child: MaterialApp(
          theme: BriskTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: briskLocales,
          home: widget,
        ),
      ),
    );
    await pump();
    return repository;
  }
}
