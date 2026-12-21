import 'dart:ui';

import 'package:meta/meta.dart';

/// Language the app is shown in.
enum AppLanguage {
  /// Follows the device language.
  system(null),
  spanish(Locale('es')),
  english(Locale('en'));

  new(this.locale);

  /// Locale to force, or `null` to follow the device.
  final Locale? locale;
}

/// Light or dark appearance.
enum AppTheme { system, light, dark }

/// Sound played when someone records that they started a car.
enum StartSound {
  /// A bundled engine starting.
  engine,

  /// No sound, only the haptic.
  off,

  /// An audio file the person picked ([AppPreferences.customStartSound]).
  custom,
}

/// Audio file picked from the phone, copied into the app's own storage.
@immutable
final class CustomStartSound {
  const new({required this.path, required this.name});

  /// Absolute path of the copy.
  final String path;

  /// Name shown in the settings, without the extension.
  final String name;

  @override
  bool operator ==(Object other) =>
      other is CustomStartSound && other.path == path && other.name == name;

  @override
  int get hashCode => Object.hash(path, name);
}

/// Per-device app preferences.
@immutable
final class AppPreferences {
  const new({
    this.language = AppLanguage.system,
    this.theme = AppTheme.system,
    this.startSound = StartSound.engine,
    this.customStartSound,
  });

  static const defaults = AppPreferences();

  final AppLanguage language;
  final AppTheme theme;
  final StartSound startSound;

  /// Last file picked for [StartSound.custom], kept while another sound is
  /// chosen so the person can switch back to it.
  final CustomStartSound? customStartSound;

  /// [startSound], falling back to the engine when the custom file is gone.
  StartSound get effectiveStartSound =>
      startSound == StartSound.custom && customStartSound == null
      ? StartSound.engine
      : startSound;

  AppPreferences copyWith({
    AppLanguage? language,
    AppTheme? theme,
    StartSound? startSound,
    CustomStartSound? customStartSound,
  }) => AppPreferences(
    language: language ?? this.language,
    theme: theme ?? this.theme,
    startSound: startSound ?? this.startSound,
    customStartSound: customStartSound ?? this.customStartSound,
  );

  @override
  bool operator ==(Object other) =>
      other is AppPreferences &&
      other.language == language &&
      other.theme == theme &&
      other.startSound == startSound &&
      other.customStartSound == customStartSound;

  @override
  int get hashCode =>
      Object.hash(language, theme, startSound, customStartSound);
}

/// Device-local persistence of [AppPreferences].
abstract interface class AppPreferencesStore {
  Future<AppPreferences> load();

  Future<void> save(AppPreferences preferences);
}

/// Plays the [StartSound] of some preferences.
abstract interface class StartSoundPlayer {
  /// Plays the start sound [preferences] pick; does nothing when it is off.
  Future<void> play(AppPreferences preferences);
}

/// Lets the person pick an audio file for [StartSound.custom].
abstract interface class StartSoundImporter {
  /// Copies a file the person picks into the app's storage, replacing the
  /// previous one; `null` when they cancel.
  Future<CustomStartSound?> importSound();
}
