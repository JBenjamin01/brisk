import 'dart:async';

import 'package:brisk/src/app/widgets/choice_dialog.dart';
import 'package:brisk/src/features/reminders/application/reminder_providers.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';
import 'package:brisk/src/features/reminders/domain/sound_importer.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Per-device reminder preferences and permission status.
class RemindersScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The user may change permissions in the system settings and come back.
    _lifecycle = AppLifecycleListener(onResume: _refreshAccess);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _refreshAccess() {
    ref
      ..invalidate(notificationAccessProvider)
      // Re-applies the plan, e.g. with exact alarms once they are allowed.
      ..invalidate(reminderAutoSyncProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = ref.watch(reminderSettingsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.remindersTitle)),
      body: switch (settings) {
        AsyncData(:final value) => _Settings(settings: value),
        AsyncError() => Center(child: Text(l10n.errorSaving)),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Settings extends ConsumerWidget {
  const new({required this.settings});

  final ReminderSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final access = ref.watch(notificationAccessProvider).value;
    final permissions = ref.read(notificationPermissionsProvider);
    final time = TimeOfDay(hour: settings.hour, minute: settings.minute);

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        if (access != null && !access.notifications)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Card.filled(
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.remindersNotificationsOff,
                      style: TextStyle(
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: () =>
                          unawaited(permissions.openNotificationSettings()),
                      child: Text(l10n.actionOpenSettings),
                    ),
                  ],
                ),
              ),
            ),
          ),
        SwitchListTile(
          title: Text(l10n.remindersEnabled),
          subtitle: Text(l10n.remindersEnabledHint),
          value: settings.enabled,
          onChanged: (enabled) =>
              _update(context, ref, settings.copyWith(enabled: enabled)),
        ),
        ListTile(
          enabled: settings.enabled,
          leading: const Icon(Icons.schedule),
          title: Text(l10n.remindersTime),
          trailing: Text(
            MaterialLocalizations.of(context).formatTimeOfDay(time),
            style: theme.textTheme.titleMedium,
          ),
          onTap: () => _pickTime(context, ref, time),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.event_outlined),
          title: Text(l10n.remindersDayBefore),
          subtitle: Text(l10n.remindersDayBeforeHint),
          value: settings.dayBefore,
          onChanged: settings.enabled
              ? (dayBefore) => _update(
                  context,
                  ref,
                  settings.copyWith(dayBefore: dayBefore),
                )
              : null,
        ),
        ListTile(
          enabled: settings.enabled,
          leading: const Icon(Icons.music_note_outlined),
          title: Text(l10n.remindersSound),
          subtitle: Text(soundLabel(l10n, settings)),
          onTap: () => unawaited(_pickSound(context, ref)),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.alarm),
          title: Text(l10n.remindersAlarmMode),
          subtitle: Text(l10n.remindersAlarmModeHint),
          value: settings.alarmMode,
          onChanged: settings.enabled
              ? (alarmMode) => unawaited(_setAlarmMode(context, ref, alarmMode))
              : null,
        ),
        if (settings.alarmMode)
          ListTile(
            enabled: settings.enabled,
            leading: const Icon(Icons.alarm_add_outlined),
            title: Text(l10n.remindersAlarmSound),
            subtitle: Text(alarmSoundLabel(l10n, settings)),
            onTap: () => unawaited(_pickAlarmSound(context, ref)),
          ),
        ListTile(
          enabled: settings.enabled,
          leading: const Icon(Icons.vibration),
          title: Text(l10n.remindersVibration),
          subtitle: Text(vibrationLabel(l10n, settings.vibration)),
          onTap: () => unawaited(_pickVibration(context, ref)),
        ),
        ListTile(
          enabled: settings.enabled,
          leading: const Icon(Icons.notifications_active_outlined),
          title: Text(l10n.remindersPreview),
          subtitle: Text(l10n.remindersPreviewHint),
          onTap: () =>
              unawaited(_preview(ref, settings, alarm: settings.alarmMode)),
        ),
        ListTile(
          enabled: settings.enabled,
          leading: const Icon(Icons.alarm_on_outlined),
          title: Text(l10n.remindersExactTitle),
          subtitle: Text(
            access?.exactAlarms ?? false
                ? l10n.remindersExactOn
                : l10n.remindersExactOff,
          ),
          trailing: access == null || access.exactAlarms
              ? null
              : TextButton(
                  onPressed: settings.enabled
                      ? () => unawaited(permissions.requestExactAlarms())
                      : null,
                  child: Text(l10n.actionAllow),
                ),
        ),
      ],
    );
  }

  Future<void> _pickTime(
    BuildContext context,
    WidgetRef ref,
    TimeOfDay initial,
  ) async {
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !context.mounted) return;
    await _update(
      context,
      ref,
      settings.copyWith(hour: picked.hour, minute: picked.minute),
    );
  }

  Future<void> _pickSound(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    const fromFiles = 'fromFiles';
    final custom = settings.customSound;
    final picked = await showChoiceDialog<String>(
      context,
      title: l10n.remindersSound,
      current: settings.effectiveSound.name,
      options: {
        for (final sound in ReminderSound.values)
          if (sound != ReminderSound.custom || custom != null)
            sound.name: soundLabel(l10n, settings.copyWith(sound: sound)),
        fromFiles: l10n.soundFromFiles,
      },
    );
    if (picked == null || !context.mounted) return;

    final ReminderSettings next;
    if (picked == fromFiles) {
      final imported = await _import(context, ref, SoundKind.notification);
      if (imported == null) return;
      next = settings.copyWith(
        sound: ReminderSound.custom,
        customSound: imported,
      );
    } else {
      next = settings.copyWith(sound: ReminderSound.values.byName(picked));
    }
    if (!context.mounted) return;
    await _update(context, ref, next);
    // Lets the person hear the new sound right away.
    await _preview(ref, next);
  }

  Future<void> _pickVibration(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final picked = await showChoiceDialog(
      context,
      title: l10n.remindersVibration,
      current: settings.vibration,
      options: {
        for (final vibration in ReminderVibration.values)
          vibration: vibrationLabel(l10n, vibration),
      },
    );
    if (picked == null || !context.mounted) return;
    final next = settings.copyWith(vibration: picked);
    await _update(context, ref, next);
    // Lets the person feel the new vibration right away.
    await _preview(ref, next);
  }

  Future<void> _setAlarmMode(
    BuildContext context,
    WidgetRef ref,
    bool alarmMode,
  ) async {
    final next = settings.copyWith(alarmMode: alarmMode);
    await _update(context, ref, next);
    // Lets the person hear what the alarm sounds like right away.
    if (alarmMode) await _preview(ref, next, alarm: true);
  }

  Future<void> _pickAlarmSound(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    const fromFiles = 'fromFiles';
    final picked = await showChoiceDialog<String>(
      context,
      title: l10n.remindersAlarmSound,
      current: settings.effectiveAlarmSound.name,
      options: {
        for (final sound in AlarmSound.values)
          if (sound != AlarmSound.custom || settings.customAlarm != null)
            sound.name: alarmSoundLabel(
              l10n,
              settings.copyWith(alarmSound: sound),
            ),
        fromFiles: l10n.soundFromFiles,
      },
    );
    if (picked == null || !context.mounted) return;

    final ReminderSettings next;
    if (picked == fromFiles) {
      final imported = await _import(context, ref, SoundKind.alarm);
      if (imported == null) return;
      next = settings.copyWith(
        alarmSound: AlarmSound.custom,
        customAlarm: imported,
      );
    } else {
      next = settings.copyWith(alarmSound: AlarmSound.values.byName(picked));
    }
    if (!context.mounted) return;
    await _update(context, ref, next);
    await _preview(ref, next, alarm: true);
  }

  /// Copies a sound the person picks from their files, explaining any
  /// failure; `null` when nothing was imported.
  Future<CustomSound?> _import(
    BuildContext context,
    WidgetRef ref,
    SoundKind kind,
  ) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    try {
      return await ref.read(soundImporterProvider).importSound(kind);
    } on SoundImportUnsupported {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.soundImportUnsupported)),
      );
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.soundImportFailed)));
    }
    return null;
  }

  Future<void> _preview(
    WidgetRef ref,
    ReminderSettings settings, {
    bool alarm = false,
  }) async {
    try {
      await ref.read(reminderSchedulerProvider).preview(settings, alarm: alarm);
    } on Exception catch (error) {
      debugPrint('Reminder preview failed: $error');
    }
  }

  Future<void> _update(
    BuildContext context,
    WidgetRef ref,
    ReminderSettings next,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.errorSaving;
    try {
      await ref.read(reminderSettingsProvider.notifier).save(next);
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }
}

/// Name of [vibration] in the current language.
String vibrationLabel(AppLocalizations l10n, ReminderVibration vibration) =>
    switch (vibration) {
      ReminderVibration.system => l10n.vibrationSystem,
      ReminderVibration.short => l10n.vibrationShort,
      ReminderVibration.long => l10n.vibrationLong,
      ReminderVibration.insistent => l10n.vibrationInsistent,
      ReminderVibration.off => l10n.vibrationOff,
    };

/// Name of the sound [settings] play, in the current language.
String soundLabel(AppLocalizations l10n, ReminderSettings settings) =>
    switch (settings.effectiveSound) {
      ReminderSound.carKey => l10n.soundCarKey,
      ReminderSound.doorbell => l10n.soundDoorbell,
      ReminderSound.chimes => l10n.soundChimes,
      ReminderSound.signal => l10n.soundSignal,
      ReminderSound.bell => l10n.soundBell,
      ReminderSound.phone => l10n.soundPhone,
      ReminderSound.custom => settings.customSound!.name,
    };

/// Name of the alarm sound [settings] play, in the current language.
String alarmSoundLabel(AppLocalizations l10n, ReminderSettings settings) =>
    switch (settings.effectiveAlarmSound) {
      AlarmSound.beeps => l10n.alarmBeeps,
      AlarmSound.digital => l10n.alarmDigital,
      AlarmSound.phone => l10n.alarmPhone,
      AlarmSound.custom => settings.customAlarm!.name,
    };
