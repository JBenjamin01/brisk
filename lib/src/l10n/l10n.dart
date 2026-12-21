import 'package:brisk/src/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

export 'package:brisk/src/l10n/generated/app_localizations.dart';

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Supported locales in fallback order: Spanish is the default for any
/// unsupported device language.
const briskLocales = [Locale('es'), Locale('en')];

/// Strings for [locale] outside the widget tree (notifications, background
/// work), falling back to Spanish like the app does.
AppLocalizations localizationsFor(Locale locale) {
  final supported = briskLocales.any(
    (l) => l.languageCode == locale.languageCode,
  );
  return lookupAppLocalizations(
    supported ? Locale(locale.languageCode) : briskLocales.first,
  );
}
