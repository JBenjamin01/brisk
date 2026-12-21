import 'dart:async';

import 'package:brisk/src/features/settings/application/app_preferences_providers.dart';
import 'package:brisk/src/features/settings/domain/app_preferences.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Per-device app settings: language and theme.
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
    final picked = await _pick(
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

  static String _themeLabel(AppLocalizations l10n, AppTheme theme) =>
      switch (theme) {
        AppTheme.system => l10n.settingsThemeSystem,
        AppTheme.light => l10n.settingsThemeLight,
        AppTheme.dark => l10n.settingsThemeDark,
      };
}

/// Opens the language picker from any screen (also before joining a
/// household) and applies the choice right away.
Future<void> pickLanguage(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final current =
      ref.read(appPreferencesProvider).value?.language ?? AppLanguage.system;
  final picked = await _pick(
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

Future<T?> _pick<T>(
  BuildContext context, {
  required String title,
  required T current,
  required Map<T, String> options,
}) => showDialog<T>(
  context: context,
  builder: (context) => SimpleDialog(
    title: Text(title),
    children: [
      RadioGroup<T>(
        groupValue: current,
        onChanged: (value) => Navigator.pop(context, value),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final MapEntry(:key, :value) in options.entries)
              RadioListTile<T>(value: key, title: Text(value)),
          ],
        ),
      ),
    ],
  ),
);
