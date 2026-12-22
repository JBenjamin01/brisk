import 'package:brisk/src/core/firebase/firebase_providers.dart';
import 'package:brisk/src/core/share.dart';
import 'package:brisk/src/features/household/application/current_household.dart';
import 'package:brisk/src/features/household/application/household_actions.dart';
import 'package:brisk/src/features/household/domain/household.dart';
import 'package:brisk/src/features/household/domain/invite_link.dart';
import 'package:brisk/src/features/household/domain/join_code.dart';
import 'package:brisk/src/features/household/domain/photo_repository.dart';
import 'package:brisk/src/features/household/presentation/invite_qr.dart';
import 'package:brisk/src/features/household/presentation/profile_photo.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Invitation code, members and membership of the current household.
class HouseholdScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final household = ref.watch(currentHouseholdProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.householdTitle)),
      body: switch (household) {
        AsyncData(value: final household?) => _Content(household: household),
        // No longer a member: the router is about to leave this screen.
        AsyncData() => const SizedBox.shrink(),
        AsyncError() => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(l10n.errorConnection, textAlign: TextAlign.center),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Content extends ConsumerWidget {
  const new({required this.household});

  final Household household;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final members = ref.watch(householdMembersProvider).value ?? const [];
    final uid = ref.watch(currentUidProvider).value;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        const SizedBox(height: 8),
        Center(
          child: EditablePhoto(
            key: const Key('household.photo'),
            photoId: PhotoIds.household,
            semanticLabel: l10n.photoHousehold,
            radius: 48,
            placeholder: const Icon(Icons.home_outlined, size: 44),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          household.name,
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        _CodeCard(household: household),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            l10n.householdMembers(members.length),
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),
        Card.outlined(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final member in members)
                _MemberTile(member: member, isMe: member.uid == uid),
            ],
          ),
        ),
        const SizedBox(height: 32),
        OutlinedButton.icon(
          onPressed: () => _leave(context, ref),
          icon: const Icon(Icons.logout),
          label: Text(l10n.actionLeaveHousehold),
          style: OutlinedButton.styleFrom(
            foregroundColor: theme.colorScheme.error,
          ),
        ),
      ],
    );
  }

  Future<void> _leave(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await _confirm(
      context,
      title: l10n.leaveHouseholdTitle(household.name),
      body: l10n.leaveHouseholdBody,
      action: l10n.actionLeave,
    );
    if (!confirmed) return;
    try {
      await ref.read(householdActionsProvider).leave();
      // The router sends the device back to onboarding.
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorConnection)));
    }
  }
}

class _CodeCard extends ConsumerWidget {
  const new({required this.household});

  final Household household;

  String get code => household.joinCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Card.filled(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(l10n.householdCodeTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            SelectableText(
              JoinCode.format(code),
              key: const Key('household.code'),
              style: theme.textTheme.displaySmall?.copyWith(
                letterSpacing: 4,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.householdCodeBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  key: const Key('household.share'),
                  onPressed: () => _share(context, ref),
                  icon: const Icon(Icons.share),
                  label: Text(l10n.actionShareInvite),
                ),
                FilledButton.tonalIcon(
                  key: const Key('household.showQr'),
                  onPressed: () => showInviteQr(context, household),
                  icon: const Icon(Icons.qr_code_2),
                  label: Text(l10n.actionShowQr),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _copy(context),
                  icon: const Icon(Icons.copy),
                  label: Text(l10n.actionCopyCode),
                ),
                TextButton.icon(
                  onPressed: () => _rotate(context, ref),
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.actionRotateCode),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _share(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(textSharerProvider)
          .share(
            l10n.inviteMessage(
              household.name,
              InviteLink.forCode(code).toString(),
              JoinCode.format(code),
            ),
            subject: l10n.inviteSubject(household.name),
          );
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
    }
  }

  Future<void> _copy(BuildContext context) async {
    final message = context.l10n.codeCopied;
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: JoinCode.format(code)));
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _rotate(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await _confirm(
      context,
      title: l10n.rotateCodeTitle,
      body: l10n.rotateCodeBody,
      action: l10n.actionRotateCode,
    );
    if (!confirmed) return;
    try {
      final code = await ref.read(householdActionsProvider).rotateCode();
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.codeRotated(JoinCode.format(code)))),
      );
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorConnection)));
    }
  }
}

class _MemberTile extends ConsumerWidget {
  const new({required this.member, required this.isMe});

  final Member member;
  final bool isMe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final initial = member.displayName.characters.first.toUpperCase();

    return ListTile(
      leading: EditablePhoto(
        key: Key('member.photo.${member.uid}'),
        photoId: PhotoIds.member(member.uid),
        // Only your own photo can be changed.
        editable: isMe,
        semanticLabel: isMe
            ? l10n.photoYours
            : l10n.photoOf(member.displayName),
        placeholder: Text(initial),
      ),
      title: Text(member.displayName),
      subtitle: isMe ? Text(l10n.memberYou) : null,
      trailing: isMe
          ? IconButton(
              tooltip: l10n.actionRename,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _rename(context, ref),
            )
          : null,
    );
  }

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(initial: member.displayName),
    );
    if (name == null || name == member.displayName) return;
    try {
      await ref.read(householdActionsProvider).rename(name);
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorConnection)));
    }
  }
}

class _RenameDialog extends StatefulWidget {
  const new({required this.initial});

  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, Member.cleanName(_controller.text));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.actionRename),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: const Key('household.renameField'),
          controller: _controller,
          autofocus: true,
          maxLength: Member.maxNameLength,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: l10n.onboardingYourName),
          validator: (value) => Member.cleanName(value ?? '') == null
              ? l10n.onboardingYourNameEmpty
              : null,
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.actionSave)),
      ],
    );
  }
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.l10n.actionCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
