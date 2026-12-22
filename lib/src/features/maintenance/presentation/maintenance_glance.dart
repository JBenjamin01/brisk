import 'dart:async';

import 'package:brisk/src/app/routes.dart';
import 'package:brisk/src/features/maintenance/application/maintenance_providers.dart';
import 'package:brisk/src/features/maintenance/domain/maintenance_summary.dart';
import 'package:brisk/src/features/maintenance/presentation/elapsed.dart';
import 'package:brisk/src/features/maintenance/presentation/service_labels.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Last time each kind of service was done for a car, and its latest
/// odometer reading. Tapping a kind opens the log filtered by it.
class MaintenanceGlance extends ConsumerWidget {
  const new({required this.carId, required this.now, super.key});

  final String carId;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final services = ref.watch(carServicesProvider(carId));

    return switch (services) {
      AsyncData(:final value) => _summary(context, MaintenanceSummary(value)),
      AsyncError() => Text(l10n.errorLoadingCars),
      _ => const LinearProgressIndicator(),
    };
  }

  Widget _summary(BuildContext context, MaintenanceSummary summary) {
    final l10n = context.l10n;
    if (summary.isEmpty) {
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
        for (final MapEntry(key: kind, value: last)
            in summary.latestByKind.entries)
          ListTile(
            key: Key('glance.${kind.name}'),
            contentPadding: EdgeInsets.zero,
            leading: Icon(serviceKindIcon(kind)),
            title: Text(serviceKindLabel(l10n, kind)),
            subtitle: Text(
              [
                formatElapsed(last.doneAt, now, l10n),
                formatServiceDate(last.doneAt, l10n),
                if (last.odometerKm case final km?) formatKm(km, l10n),
              ].join(' · '),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => unawaited(
              context.push(Routes.carMaintenance(carId, kind: kind)),
            ),
          ),
      ],
    );
  }
}
