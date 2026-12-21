import 'dart:async';

import 'package:brisk/src/app/widgets/choice_dialog.dart';
import 'package:brisk/src/features/settings/application/app_preferences_providers.dart';
import 'package:brisk/src/features/settings/domain/app_preferences.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Per-device app settings: language, theme and the start sound.
class SettingsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final preferences =
        ref.watch(appPreferencesProvider).value ?? AppPreferences.defaults;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          ListTile(
            leading: const Icon(Icons.translate),
            title: Text(l10n.settingsLanguage),
            subtitle: Text(languageLabel(l10n, preferences.language)),
            onTap: () => unawaited(pickLanguage(context, ref)),
          ),
          ListTile(
            leading: const Icon(Icons.brightness_6_outlined),
            title: Text(l10n.settingsTheme),
            subtitle: Text(_themeLabel(l10n, preferences.theme)),
            onTap: () => unawaited(_pickTheme(context, ref, preferences.theme)),
          ),
          ListTile(
            leading: const Icon(Icons.car_repair_outlined),
            title: Text(l10n.settingsStartSound),
            subtitle: Text(startSoundLabel(l10n, preferences)),
            onTap: () => unawaited(_pickStartSound(context, ref, preferences)),
          ),
        ],
      ),
    );
  }

  Future<void> _pickTheme(
    BuildContext context,
    WidgetRef ref,
    AppTheme current,
  ) async {
    final l10n = context.l10n;
    final picked = await showChoiceDialog(
      context,
      title: l10n.settingsTheme,
      current: current,
      options: {
        for (final theme in AppTheme.values) theme: _themeLabel(l10n, theme),
      },
    );
    if (picked != null) {
      await ref.read(appPreferencesProvider.notifier).setTheme(picked);
    }
  }

  Future<void> _pickStartSound(
    BuildContext context,
    WidgetRef ref,
    AppPreferences preferences,
  ) async {
    final l10n = context.l10n;
    const fromFiles = 'fromFiles';
    final picked = await showChoiceDialog<String>(
      context,
      title: l10n.settingsStartSound,
      current: preferences.effectiveStartSound.name,
      options: {
        for (final sound in StartSound.values)
          if (sound != StartSound.custom ||
              preferences.customStartSound != null)
            sound.name: startSoundLabel(
              l10n,
              preferences.copyWith(startSound: sound),
            ),
        fromFiles: l10n.soundFromFiles,
      },
    );
    if (picked == null || !context.mounted) return;

    final controller = ref.read(appPreferencesProvider.notifier);
    if (picked == fromFiles) {
      final messenger = ScaffoldMessenger.of(context);
      try {
        final imported = await ref
            .read(startSoundImporterProvider)
            .importSound();
        if (imported == null) return;
        await controller.setStartSound(StartSound.custom, custom: imported);
      } on Exception {
        messenger.showSnackBar(SnackBar(content: Text(l10n.soundImportFailed)));
        return;
      }
    } else {
      await controller.setStartSound(StartSound.values.byName(picked));
    }
    // Lets the person hear the new sound right away.
    final next = ref.read(appPreferencesProvider).value;
    if (next == null) return;
    try {
      await ref.read(startSoundPlayerProvider).play(next);
    } on Exception catch (error) {
      debugPrint('Start sound sample failed: $error');
    }
  }

  static String _themeLabel(AppLocalizations l10n, AppTheme theme) =>
      switch (theme) {
        AppTheme.system => l10n.settingsThemeSystem,
        AppTheme.light => l10n.settingsThemeLight,
        AppTheme.dark => l10n.settingsThemeDark,
      };
}

/// Name of the start sound [preferences] play, in the current language.
String startSoundLabel(AppLocalizations l10n, AppPreferences preferences) =>
    switch (preferences.effectiveStartSound) {
      StartSound.engine => l10n.startSoundEngine,
      StartSound.off => l10n.startSoundOff,
      StartSound.custom => preferences.customStartSound!.name,
    };

/// Opens the language picker from any screen (also before joining a
/// household) and applies the choice right away.
Future<void> pickLanguage(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final current =
      ref.read(appPreferencesProvider).value?.language ?? AppLanguage.system;
  final picked = await showChoiceDialog(
    context,
    title: l10n.settingsLanguage,
    current: current,
    options: {
      for (final language in AppLanguage.values)
        language: languageLabel(l10n, language),
    },
  );
  if (picked != null) {
    await ref.read(appPreferencesProvider.notifier).setLanguage(picked);
  }
}

/// Name of [language]. Languages are written in themselves so anyone can
/// find theirs whatever the app is currently shown in.
String languageLabel(AppLocalizations l10n, AppLanguage language) =>
    switch (language) {
      AppLanguage.system => l10n.settingsLanguageSystem,
      AppLanguage.spanish => 'Español',
      AppLanguage.english => 'English',
    };

/// App bar button that opens the language picker.
class LanguageButton extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    tooltip: context.l10n.settingsLanguage,
    icon: const Icon(Icons.translate),
    onPressed: () => unawaited(pickLanguage(context, ref)),
  );
}
