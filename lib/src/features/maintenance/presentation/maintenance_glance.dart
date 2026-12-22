import 'dart:async';

import 'package:brisk/src/app/routes.dart';
import 'package:brisk/src/features/maintenance/application/maintenance_providers.dart';
import 'package:brisk/src/features/maintenance/domain/maintenance_summary.dart';
import 'package:brisk/src/features/maintenance/domain/service_plan.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:brisk/src/features/maintenance/presentation/elapsed.dart';
import 'package:brisk/src/features/maintenance/presentation/plan_labels.dart';
import 'package:brisk/src/features/maintenance/presentation/service_labels.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Last time each kind of service was done for a car, where its reminder
/// stands, and the car's latest odometer reading. Tapping a kind opens the
/// log filtered by it, where its reminder can be set.
class MaintenanceGlance extends ConsumerWidget {
  const new({required this.carId, required this.now, super.key});

  final String carId;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final services = ref.watch(carServicesProvider(carId));
    final plans = ref.watch(carPlansProvider(carId)).value ?? const {};

    return switch (services) {
      AsyncData(:final value) => _summary(
        context,
        MaintenanceSummary(value),
        plans,
      ),
      AsyncError() => Text(l10n.errorLoadingCars),
      _ => const LinearProgressIndicator(),
    };
  }

  Widget _summary(
    BuildContext context,
    MaintenanceSummary summary,
    Map<ServiceKind, ServicePlan> plans,
  ) {
    final l10n = context.l10n;
    // Logged kinds by recency, then reminders of kinds never logged.
    final kinds = [
      ...summary.kinds,
      for (final kind in ServiceKind.values)
        if (plans.containsKey(kind) && !summary.latestByKind.containsKey(kind))
          kind,
    ];
    if (kinds.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(l10n.maintenanceNothingYet),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (summary.odometerKm case final km?)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                const Icon(Icons.speed, size: 20),
                const SizedBox(width: 8),
                Text(l10n.maintenanceOdometer(formatKm(km, l10n))),
              ],
            ),
          ),
        for (final kind in kinds)
          _KindTile(
            carId: carId,
            kind: kind,
            last: summary.latestByKind[kind],
            status: switch (plans[kind]) {
              final plan? => PlanStatus(plan, summary, now),
              null => null,
            },
            now: now,
          ),
      ],
    );
  }
}

class _KindTile extends StatelessWidget {
  const new({
    required this.carId,
    required this.kind,
    required this.last,
    required this.status,
    required this.now,
  });

  final String carId;
  final ServiceKind kind;
  final ServiceRecord? last;
  final PlanStatus? status;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final last = this.last;
    final status = this.status;

    return ListTile(
      key: Key('glance.${kind.name}'),
      contentPadding: EdgeInsets.zero,
      leading: Icon(serviceKindIcon(kind)),
      title: Text(serviceKindLabel(l10n, kind)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            last == null
                ? l10n.planNoRecord
                : [
                    formatElapsed(last.doneAt, now, l10n),
                    formatServiceDate(last.doneAt, l10n),
                    if (last.odometerKm case final km?) formatKm(km, l10n),
                  ].join(' · '),
          ),
          if (status != null && last != null) ...[
            const SizedBox(height: 4),
            PlanBadge(
              urgency: status.urgency,
              text: planStatusText(l10n, status, now),
            ),
          ],
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () =>
          unawaited(context.push(Routes.carMaintenance(carId, kind: kind))),
    );
  }
}
