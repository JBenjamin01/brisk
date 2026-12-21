import 'dart:async';

import 'package:brisk/src/features/reminders/application/reminder_providers.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Explains reminders and asks for the notification permission the first
/// time [child] is shown, if notifications are off.
class ReminderPermissionPrompt extends ConsumerStatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<ReminderPermissionPrompt> createState() =>
      _ReminderPermissionPromptState();
}

class _ReminderPermissionPromptState
    extends ConsumerState<ReminderPermissionPrompt> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_maybeAsk()));
  }

  Future<void> _maybeAsk() async {
    final permissions = ref.read(notificationPermissionsProvider);
    final bool shouldAsk;
    try {
      shouldAsk = await permissions.shouldAsk();
    } on Exception {
      return;
    }
    if (!shouldAsk || !mounted) return;

    final l10n = context.l10n;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.notifications_active_outlined),
        title: Text(l10n.reminderPermissionTitle),
        content: Text(l10n.reminderPermissionBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.actionNotNow),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.actionTurnOn),
          ),
        ],
      ),
    );
    await (accepted ?? false ? permissions.request() : permissions.dismiss());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
