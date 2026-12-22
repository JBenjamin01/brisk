import 'dart:async';

import 'package:brisk/src/core/providers.dart';
import 'package:brisk/src/features/cars/presentation/cars_providers.dart';
import 'package:brisk/src/features/maintenance/application/maintenance_providers.dart';
import 'package:brisk/src/features/maintenance/presentation/maintenance_flow.dart';
import 'package:brisk/src/features/maintenance/presentation/service_tile.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Full maintenance log of one car.
class MaintenanceScreen extends ConsumerWidget {
  const new({required this.carId, super.key});

  final String carId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final carName = ref.watch(carProvider(carId)).value?.name;
    final services = ref.watch(carServicesProvider(carId));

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
            carId: carId,
            now: ref.read(nowProvider).value ?? ref.read(clockProvider).now(),
          ),
        ),
        icon: const Icon(Icons.add),
        label: Text(l10n.actionLogService),
      ),
      body: switch (services) {
        AsyncData(:final value) when value.isEmpty => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(l10n.maintenanceEmpty, textAlign: TextAlign.center),
          ),
        ),
        AsyncData(:final value) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [for (final record in value) ServiceTile(record: record)],
        ),
        AsyncError() => Center(child: Text(l10n.errorLoadingCars)),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
