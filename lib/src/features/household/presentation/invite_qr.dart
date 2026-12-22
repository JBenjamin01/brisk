import 'package:brisk/src/features/household/domain/household.dart';
import 'package:brisk/src/features/household/domain/invite_link.dart';
import 'package:brisk/src/features/household/domain/join_code.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Shows the invitation link of [household] as a QR code, for someone next to
/// the person to scan with their camera or from Brisk.
Future<void> showInviteQr(BuildContext context, Household household) =>
    showDialog<void>(
      context: context,
      builder: (context) => _InviteQrDialog(household: household),
    );

class _InviteQrDialog extends StatelessWidget {
  const new({required this.household});

  final Household household;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(household.name, textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Dark on white whatever the theme: cameras read it best.
          DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              // A fixed size: the dialog measures its content, and the QR
              // view cannot report an intrinsic size.
              child: SizedBox.square(
                dimension: 220,
                child: QrImageView(
                  key: const Key('household.qr'),
                  data: InviteLink.forCode(household.joinCode).toString(),
                  padding: EdgeInsets.zero,
                  backgroundColor: Colors.white,
                  semanticsLabel: l10n.actionShowQr,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            JoinCode.format(household.joinCode),
            style: theme.textTheme.titleLarge?.copyWith(
              letterSpacing: 3,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.inviteQrHint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionClose),
        ),
      ],
    );
  }
}
