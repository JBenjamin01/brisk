import 'dart:async';

import 'package:brisk/src/core/providers.dart';
import 'package:brisk/src/features/cars/presentation/cars_providers.dart';
import 'package:brisk/src/features/maintenance/application/maintenance_providers.dart';
import 'package:brisk/src/features/maintenance/domain/maintenance_summary.dart';
import 'package:brisk/src/features/maintenance/domain/service_plan.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:brisk/src/features/maintenance/presentation/maintenance_flow.dart';
import 'package:brisk/src/features/maintenance/presentation/plan_card.dart';
import 'package:brisk/src/features/maintenance/presentation/service_labels.dart';
import 'package:brisk/src/features/maintenance/presentation/service_tile.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Full maintenance log of one car, optionally filtered by kind.
class MaintenanceScreen extends ConsumerStatefulWidget {
  const new({required this.carId, this.kind, super.key});

  final String carId;

  /// Kind shown when the screen opens; `null` for every entry.
  final ServiceKind? kind;

  @override
  ConsumerState<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends ConsumerState<MaintenanceScreen> {
  late ServiceKind? _kind = widget.kind;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final carName = ref.watch(carProvider(widget.carId)).value?.name;
    final services = ref.watch(carServicesProvider(widget.carId));
    final plans = ref.watch(carPlansProvider(widget.carId)).value ?? const {};
    final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.maintenanceTitle),
            if (carName != null)
              Text(carName, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => unawaited(
          logService(
            context,
            ref,
            carId: widget.carId,
            now: ref.read(nowProvider).value ?? ref.read(clockProvider).now(),
            kind: _kind,
          ),
        ),
        icon: const Icon(Icons.add),
        label: Text(l10n.actionLogService),
      ),
      body: switch (services) {
        AsyncData(:final value) when value.isEmpty && _kind == null => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(l10n.maintenanceEmpty, textAlign: TextAlign.center),
          ),
        ),
        AsyncData(:final value) => _Log(
          carId: widget.carId,
          services: value,
          plans: plans,
          now: now,
          kind: _kind,
          onKind: (kind) => setState(() => _kind = kind),
        ),
        AsyncError() => Center(child: Text(l10n.errorLoadingCars)),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Log extends StatelessWidget {
  const new({
    required this.carId,
    required this.services,
    required this.plans,
    required this.now,
    required this.kind,
    required this.onKind,
  });

  final String carId;
  final List<ServiceRecord> services;
  final Map<ServiceKind, ServicePlan> plans;
  final DateTime now;
  final ServiceKind? kind;
  final ValueChanged<ServiceKind?> onKind;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Chips in the usual order of the kinds, for kinds in the log or with a
    // reminder, plus the selected one so it can be cleared after its last
    // entry is deleted.
    final summary = MaintenanceSummary(services);
    final logged = summary.kinds.toSet();
    final kinds = [
      for (final k in ServiceKind.values)
        if (logged.contains(k) || plans.containsKey(k) || k == kind) k,
    ];
    final shown = [
      for (final service in services)
        if (kind == null || service.kind == kind) service,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                key: const Key('maintenance.filter.all'),
                label: Text(l10n.maintenanceFilterAll),
                selected: kind == null,
                onSelected: (_) => onKind(null),
              ),
              for (final k in kinds) ...[
                const SizedBox(width: 8),
                ChoiceChip(
                  key: Key('maintenance.filter.${k.name}'),
                  avatar: Icon(serviceKindIcon(k)),
                  label: Text(serviceKindLabel(l10n, k)),
                  selected: k == kind,
                  showCheckmark: false,
                  onSelected: (_) => onKind(k),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (kind case final kind?) ...[
          PlanCard(
            carId: carId,
            kind: kind,
            plan: plans[kind],
            summary: summary,
            now: now,
          ),
          const SizedBox(height: 8),
        ],
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Text(
              l10n.maintenanceKindEmpty(serviceKindLabel(l10n, kind!)),
              textAlign: TextAlign.center,
            ),
          ),
        for (final record in shown) ServiceTile(record: record),
      ],
    );
  }
}
