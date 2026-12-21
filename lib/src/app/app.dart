import 'dart:async';

import 'package:brisk/src/app/router.dart';
import 'package:brisk/src/app/splash.dart';
import 'package:brisk/src/app/theme.dart';
import 'package:brisk/src/core/firebase/firebase_providers.dart';
import 'package:brisk/src/features/household/application/current_household.dart';
import 'package:brisk/src/features/household/application/session_controller.dart';
import 'package:brisk/src/features/reminders/application/reminder_providers.dart';
import 'package:brisk/src/features/settings/application/app_preferences_providers.dart';
import 'package:brisk/src/features/settings/domain/app_preferences.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class BriskApp extends ConsumerWidget {
  const new({super.key, this.locale});

  /// Forces a locale (tests, previews). Defaults to the language picked in
  /// the settings, or the device language.
  final Locale? locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startup = ref.watch(appStartupProvider);
    final preferences = ref.watch(appPreferencesProvider);
    final chosen = preferences.value ?? AppPreferences.defaults;
    final locale = this.locale ?? chosen.language.locale;
    final themeMode = switch (chosen.theme) {
      AppTheme.system => ThemeMode.system,
      AppTheme.light => ThemeMode.light,
      AppTheme.dark => ThemeMode.dark,
    };

    // Waits for the preferences too, so the app never flashes in the wrong
    // language or theme.
    if (!startup.hasValue || preferences.isLoading) {
      return MaterialApp(
        onGenerateTitle: (context) => context.l10n.appTitle,
        debugShowCheckedModeBanner: false,
        theme: BriskTheme.light(),
        darkTheme: BriskTheme.dark(),
        themeMode: themeMode,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: briskLocales,
        home: startup.hasError && !startup.isLoading
            ? _StartupError(onRetry: () => ref.invalidate(currentUidProvider))
            : const BriskSplash(),
      );
    }

    // Another device may have removed this one, or it left elsewhere: the
    // household stops being visible, so forget it and go back to onboarding.
    ref.listen(currentHouseholdProvider, (_, next) {
      if (next case AsyncData(value: null)
          when ref.read(currentHouseholdIdProvider) != null) {
        unawaited(ref.read(sessionProvider.notifier).clear());
      }
    });

    // Keeps scheduled reminders in step with the cars while the app runs.
    ref.listen(reminderAutoSyncProvider, (_, _) {});

    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: BriskTheme.light(),
      darkTheme: BriskTheme.dark(),
      themeMode: themeMode,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: briskLocales,
      routerConfig: ref.watch(routerProvider),
    );
  }
}

class _StartupError extends StatelessWidget {
  const new({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 56),
              const SizedBox(height: 16),
              Text(l10n.startupError, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: onRetry,
                child: Text(l10n.actionRetry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
