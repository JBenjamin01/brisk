import 'dart:async';

import 'package:brisk/src/features/maintenance/domain/maintenance_summary.dart';
import 'package:brisk/src/features/maintenance/domain/service_plan.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:brisk/src/features/maintenance/presentation/maintenance_flow.dart';
import 'package:brisk/src/features/maintenance/presentation/plan_labels.dart';
import 'package:brisk/src/features/maintenance/presentation/service_labels.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The reminder of one kind for a car: its interval and where it stands, or
/// an invitation to set one.
class PlanCard extends ConsumerWidget {
  const new({
    required this.carId,
    required this.kind,
    required this.plan,
    required this.summary,
    required this.now,
    super.key,
  });

  final String carId;
  final ServiceKind kind;
  final ServicePlan? plan;
  final MaintenanceSummary summary;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final plan = this.plan;
    final status = plan == null ? null : PlanStatus(plan, summary, now);
    final due = status?.dueDate;

    return Card.filled(
      key: const Key('maintenance.plan'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Icon(
              plan == null
                  ? Icons.notifications_none
                  : Icons.notifications_active_outlined,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.planTitle, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    plan == null ? l10n.planNone : planIntervalText(l10n, plan),
                  ),
                  if (status != null) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        PlanBadge(
                          urgency: status.urgency,
                          text: planStatusText(l10n, status, now),
                        ),
                        if (due != null)
                          Text(
                            l10n.planNext(formatServiceDate(due, l10n)),
                            style: theme.textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (plan == null)
              TextButton(
                key: const Key('maintenance.plan.set'),
                onPressed: () => _edit(context, ref),
                child: Text(l10n.actionSetReminder),
              )
            else
              IconButton(
                key: const Key('maintenance.plan.edit'),
                tooltip: l10n.actionEdit,
                onPressed: () => _edit(context, ref),
                icon: const Icon(Icons.edit_outlined),
              ),
          ],
        ),
      ),
    );
  }

  void _edit(BuildContext context, WidgetRef ref) => unawaited(
    editPlan(context, ref, carId: carId, kind: kind, current: plan),
  );
}
