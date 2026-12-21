import 'dart:async';

import 'package:brisk/src/features/reminders/application/reminder_providers.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';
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
