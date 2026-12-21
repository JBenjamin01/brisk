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

/// Per-device app preferences.
@immutable
final class AppPreferences {
  const new({this.language = AppLanguage.system, this.theme = AppTheme.system});

  static const defaults = AppPreferences();

  final AppLanguage language;
  final AppTheme theme;

  AppPreferences copyWith({AppLanguage? language, AppTheme? theme}) =>
      AppPreferences(
        language: language ?? this.language,
        theme: theme ?? this.theme,
      );

  @override
  bool operator ==(Object other) =>
      other is AppPreferences &&
      other.language == language &&
      other.theme == theme;

  @override
  int get hashCode => Object.hash(language, theme);
}

/// Device-local persistence of [AppPreferences].
abstract interface class AppPreferencesStore {
  Future<AppPreferences> load();

  Future<void> save(AppPreferences preferences);
}
