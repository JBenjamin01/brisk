import 'dart:async';

import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:brisk/src/features/maintenance/presentation/maintenance_flow.dart';
import 'package:brisk/src/features/maintenance/presentation/service_labels.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// One entry of the maintenance log, with a delete button.
class ServiceTile extends ConsumerWidget {
  const new({required this.record, super.key});

  final ServiceRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final details = [
      formatServiceDate(record.doneAt, l10n),
      if (record.odometerKm case final km?) formatKm(km, l10n),
      if (record.cost case final cost?) formatCost(cost, l10n),
      if (record.by.isNotEmpty) record.by,
    ].join(' · ');

    return ListTile(
      key: Key('service.${record.id}'),
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(child: Icon(serviceKindIcon(record.kind))),
      title: Text(serviceKindLabel(l10n, record.kind)),
      subtitle: Text([details, ?record.note].join('\n')),
      isThreeLine: record.note != null,
      trailing: IconButton(
        tooltip: l10n.actionDeleteService,
        icon: const Icon(Icons.close),
        onPressed: () => unawaited(deleteService(context, ref, record)),
      ),
    );
  }
}
