import 'package:brisk/src/features/maintenance/application/maintenance_providers.dart';
import 'package:brisk/src/features/maintenance/domain/service_plan.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:brisk/src/features/maintenance/presentation/plan_sheet.dart';
import 'package:brisk/src/features/maintenance/presentation/service_form_sheet.dart';
import 'package:brisk/src/features/maintenance/presentation/service_labels.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for a new entry of [carId] and saves it.
Future<void> logService(
  BuildContext context,
  WidgetRef ref, {
  required String carId,
  required DateTime now,
  ServiceKind? kind,
}) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final draft = await showServiceFormSheet(context, now: now, kind: kind);
  if (draft == null) return;
  try {
    await ref.read(maintenanceActionsProvider).log(carId, draft);
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.serviceLogged(serviceKindLabel(l10n, draft.kind))),
      ),
    );
  } on Exception {
    messenger.showSnackBar(SnackBar(content: Text(l10n.errorSaving)));
  }
}

/// Deletes [record], offering to undo it.
Future<void> deleteService(
  BuildContext context,
  WidgetRef ref,
  ServiceRecord record,
) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final actions = ref.read(maintenanceActionsProvider);
  try {
    await actions.delete(record);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.serviceDeleted),
          action: SnackBarAction(
            label: l10n.actionUndo,
            onPressed: () => actions.restore(record),
          ),
        ),
      );
  } on Exception {
    messenger.showSnackBar(SnackBar(content: Text(l10n.errorSaving)));
  }
}

/// Opens the reminder sheet of [kind] for [carId] and saves the choice.
Future<void> editPlan(
  BuildContext context,
  WidgetRef ref, {
  required String carId,
  required ServiceKind kind,
  ServicePlan? current,
}) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final result = await showPlanSheet(
    context,
    carId: carId,
    kind: kind,
    current: current,
  );
  if (result == null) return;
  final actions = ref.read(maintenanceActionsProvider);
  try {
    if (result.plan case final plan?) {
      await actions.savePlan(plan);
    } else {
      await actions.removePlan(carId, kind);
    }
  } on Exception {
    messenger.showSnackBar(SnackBar(content: Text(l10n.errorSaving)));
  }
}
