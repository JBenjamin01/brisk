import 'dart:ui';

import 'package:brisk/src/features/settings/data/app_preferences_stores.dart';
import 'package:brisk/src/features/settings/data/start_sound.dart';
import 'package:brisk/src/features/settings/domain/app_preferences.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final appPreferencesStoreProvider = Provider<AppPreferencesStore>(
  (ref) => SharedPreferencesAppPreferencesStore(),
);

final startSoundPlayerProvider = Provider<StartSoundPlayer>(
  (ref) => AudioStartSoundPlayer(),
);

final startSoundImporterProvider = Provider<StartSoundImporter>(
  (ref) => const FileStartSoundImporter(),
);

/// App preferences of this device.
final class AppPreferencesController extends AsyncNotifier<AppPreferences> {
  @override
  Future<AppPreferences> build() =>
      ref.watch(appPreferencesStoreProvider).load();

  Future<void> setLanguage(AppLanguage language) =>
      _save((preferences) => preferences.copyWith(language: language));

  Future<void> setTheme(AppTheme theme) =>
      _save((preferences) => preferences.copyWith(theme: theme));

  Future<void> setStartSound(StartSound sound, {CustomStartSound? custom}) =>
      _save(
        (preferences) =>
            preferences.copyWith(startSound: sound, customStartSound: custom),
      );

  Future<void> _save(AppPreferences Function(AppPreferences) change) async {
    final next = change(state.value ?? AppPreferences.defaults);
    state = AsyncData(next);
    await ref.read(appPreferencesStoreProvider).save(next);
  }
}

final appPreferencesProvider =
    AsyncNotifierProvider<AppPreferencesController, AppPreferences>(
      AppPreferencesController.new,
    );

/// Strings in the language the user picked, for text shown outside the widget
/// tree such as notifications.
AppLocalizations localizationsForLanguage(AppLanguage language) =>
    localizationsFor(language.locale ?? PlatformDispatcher.instance.locale);
