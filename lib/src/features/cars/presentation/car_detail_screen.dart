import 'dart:async';

import 'package:brisk/src/app/routes.dart';
import 'package:brisk/src/core/providers.dart';
import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/domain/car_schedule.dart';
import 'package:brisk/src/features/cars/domain/start_record.dart';
import 'package:brisk/src/features/cars/presentation/car_actions.dart';
import 'package:brisk/src/features/cars/presentation/car_form_sheet.dart';
import 'package:brisk/src/features/cars/presentation/car_look_labels.dart';
import 'package:brisk/src/features/cars/presentation/cars_providers.dart';
import 'package:brisk/src/features/cars/presentation/formatters.dart';
import 'package:brisk/src/features/cars/presentation/record_start_flow.dart';
import 'package:brisk/src/features/cars/presentation/widgets/car_card.dart';
import 'package:brisk/src/features/cars/presentation/widgets/car_silhouette.dart';
import 'package:brisk/src/features/maintenance/presentation/maintenance_flow.dart';
import 'package:brisk/src/features/maintenance/presentation/maintenance_glance.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Detail of one car: status, back-dated starts, maintenance, history, edit
/// and delete.
class CarDetailScreen extends ConsumerWidget {
  const new({required this.carId, super.key});

  final String carId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final car = ref.watch(carProvider(carId));

    return switch (car) {
      AsyncData(value: final car?) => _CarDetail(car: car),
      AsyncData() => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.carNotFound)),
      ),
      AsyncError() => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.errorLoadingCars)),
      ),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
    };
  }
}

class _CarDetail extends ConsumerWidget {
  const new({required this.car});

  final Car car;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final now = ref.watch(nowProvider).value ?? ref.watch(clockProvider).now();
    final history = ref.watch(historyProvider(car.id));

    return Scaffold(
      appBar: AppBar(
        title: Text(car.name),
        actions: [
          IconButton(
            tooltip: l10n.actionEdit,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _edit(context, ref),
          ),
          IconButton(
            tooltip: l10n.actionDeleteCar,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(context, ref),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Center(
            child: Semantics(
              label: l10n.carLookDescription(
                carColorLabel(l10n, car.color),
                carTypeLabel(l10n, car.type),
              ),
              child: CarSilhouette(
                type: car.type,
                color: car.color,
                width: 240,
              ),
            ),
          ),
          const SizedBox(height: 8),
          CarCard(
            schedule: CarSchedule(car, now),
            now: now,
            onStarted: () => recordStartWithUndo(context, ref, car),
            showSilhouette: false,
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => recordPastStart(context, ref, car, now),
            icon: const Icon(Icons.history),
            label: Text(l10n.actionRecordPastStart),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.maintenanceTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          MaintenanceGlance(carId: car.id, now: now),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  key: const Key('car.logService'),
                  onPressed: () => unawaited(
                    logService(context, ref, carId: car.id, now: now),
                  ),
                  icon: const Icon(Icons.build_outlined),
                  label: Text(l10n.actionLogService),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('car.maintenance'),
                  onPressed: () =>
                      unawaited(context.push(Routes.carMaintenance(car.id))),
                  icon: const Icon(Icons.list_alt),
                  label: Text(l10n.actionMaintenanceLog),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            l10n.historyTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          switch (history) {
            AsyncData(:final value) when value.isEmpty => Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(l10n.historyEmpty),
            ),
            AsyncData(:final value) => Column(
              children: [
                for (final record in value)
                  _HistoryTile(record: record, now: now),
              ],
            ),
            AsyncError() => Text(l10n.errorLoadingCars),
            _ => const LinearProgressIndicator(),
          },
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final result = await showCarFormSheet(context, car: car);
    if (result == null) return;
    try {
      await ref.read(carActionsProvider).updateCar(car.id, result);
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorSaving)));
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteCarTitle(car.name)),
        content: Text(l10n.deleteCarBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.actionDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(carActionsProvider).deleteCar(car.id);
      if (navigator.canPop()) navigator.pop();
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorSaving)));
    }
  }
}

class _HistoryTile extends ConsumerWidget {
  const new({required this.record, required this.now});

  final StartRecord record;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.power_settings_new),
      title: Text(formatMoment(record.startedAt, now, l10n)),
      subtitle: record.startedBy.isEmpty ? null : Text(record.startedBy),
      trailing: IconButton(
        tooltip: l10n.actionDeleteStart,
        icon: const Icon(Icons.close),
        onPressed: () =>
            unawaited(ref.read(carActionsProvider).undoStart(record)),
      ),
    );
  }
}
