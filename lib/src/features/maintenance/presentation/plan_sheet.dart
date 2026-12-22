import 'package:brisk/src/features/maintenance/domain/service_plan.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:brisk/src/features/maintenance/presentation/service_labels.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// What the person chose in [PlanSheet]: a plan to save, or `plan: null` to
/// remove the current one.
typedef PlanSheetResult = ({ServicePlan? plan});

/// Bottom sheet to set, change or remove the reminder of a car and kind.
/// Returns `null` when dismissed.
Future<PlanSheetResult?> showPlanSheet(
  BuildContext context, {
  required String carId,
  required ServiceKind kind,
  ServicePlan? current,
}) => showModalBottomSheet<PlanSheetResult>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => PlanSheet(carId: carId, kind: kind, current: current),
);

class PlanSheet extends StatefulWidget {
  const new({required this.carId, required this.kind, this.current, super.key});

  final String carId;
  final ServiceKind kind;
  final ServicePlan? current;

  @override
  State<PlanSheet> createState() => _PlanSheetState();
}

class _PlanSheetState extends State<PlanSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _months = TextEditingController(
    text: widget.current?.everyMonths?.toString() ?? '',
  );
  late final _km = TextEditingController(
    text: widget.current?.everyKm?.toString() ?? '',
  );
  bool _empty = false;

  @override
  void dispose() {
    _months.dispose();
    _km.dispose();
    super.dispose();
  }

  void _submit() {
    final months = int.tryParse(_months.text.trim());
    final km = int.tryParse(_km.text.trim());
    setState(() => _empty = months == null && km == null);
    if (!_formKey.currentState!.validate() || _empty) return;
    Navigator.of(context).pop<PlanSheetResult>((
      plan: ServicePlan(
        carId: widget.carId,
        kind: widget.kind,
        everyMonths: months,
        everyKm: km,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final number = NumberFormat.decimalPattern(l10n.localeName);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(serviceKindIcon(widget.kind)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${l10n.planTitle}: '
                    '${serviceKindLabel(l10n, widget.kind)}',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l10n.planHint, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('planForm.months'),
                    controller: _months,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: l10n.planMonthsField,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        ServicePlan.isValidMonths(int.tryParse(value ?? ''))
                        ? null
                        : l10n.planMonthsInvalid(
                            ServicePlan.minMonths,
                            ServicePlan.maxMonths,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    key: const Key('planForm.km'),
                    controller: _km,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: l10n.planKmField,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        ServicePlan.isValidKm(int.tryParse(value ?? ''))
                        ? null
                        : l10n.planKmInvalid(
                            number.format(ServicePlan.minKm),
                            number.format(ServicePlan.maxKm),
                          ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _empty ? l10n.planNeedsOne : l10n.planKmHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: _empty ? theme.colorScheme.error : null,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('planForm.submit'),
              onPressed: _submit,
              child: Text(l10n.actionSave),
            ),
            if (widget.current != null) ...[
              const SizedBox(height: 8),
              TextButton(
                key: const Key('planForm.remove'),
                onPressed: () =>
                    Navigator.of(context).pop<PlanSheetResult>((plan: null)),
                child: Text(l10n.actionRemoveReminder),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
