import 'dart:async';

import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/presentation/car_actions.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Records a start for [car] (now, or at [at]) and shows a snackbar with undo.
Future<void> recordStartWithUndo(
  BuildContext context,
  WidgetRef ref,
  Car car, {
  DateTime? at,
}) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final actions = ref.read(carActionsProvider);
  unawaited(HapticFeedback.mediumImpact());

  try {
    final record = at == null
        ? await actions.startNow(car.id)
        : await actions.startAt(car.id, at);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.startRecorded(car.name)),
          // Snackbars with an action persist by default; undo is only
          // offered for a short time.
          persist: false,
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: l10n.actionUndo,
            onPressed: () => unawaited(actions.undoStart(record)),
          ),
        ),
      );
  } on Exception {
    messenger.showSnackBar(SnackBar(content: Text(l10n.errorSaving)));
  }
}

/// Asks for a past date and time, then records the start.
Future<void> recordPastStart(
  BuildContext context,
  WidgetRef ref,
  Car car,
  DateTime now,
) async {
  final date = await showDatePicker(
    context: context,
    initialDate: now,
    firstDate: now.subtract(const Duration(days: 90)),
    lastDate: now,
  );
  if (date == null || !context.mounted) return;

  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(now),
  );
  if (time == null || !context.mounted) return;

  var at = DateTime(date.year, date.month, date.day, time.hour, time.minute);
  if (at.isAfter(now)) at = now;
  await recordStartWithUndo(context, ref, car, at: at);
}
