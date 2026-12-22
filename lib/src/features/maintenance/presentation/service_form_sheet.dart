import 'package:brisk/src/core/calendar.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:brisk/src/features/maintenance/presentation/service_labels.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom sheet to log a maintenance entry. Returns `null` when dismissed.
Future<ServiceDraft?> showServiceFormSheet(
  BuildContext context, {
  required DateTime now,
  ServiceKind? kind,
}) => showModalBottomSheet<ServiceDraft>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => ServiceFormSheet(now: now, kind: kind),
);

class ServiceFormSheet extends StatefulWidget {
  const new({required this.now, this.kind, super.key});

  final DateTime now;

  /// Kind selected when the sheet opens.
  final ServiceKind? kind;

  @override
  State<ServiceFormSheet> createState() => _ServiceFormSheetState();
}

class _ServiceFormSheetState extends State<ServiceFormSheet> {
  /// How far back an entry can be dated.
  static const _maxYearsBack = 5;

  final _formKey = GlobalKey<FormState>();
  final _odometer = TextEditingController();
  final _cost = TextEditingController();
  final _note = TextEditingController();
  late ServiceKind _kind = widget.kind ?? ServiceKind.fuel;
  late DateTime _day = widget.now.startOfDay;

  @override
  void dispose() {
    _odometer.dispose();
    _cost.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    final today = widget.now.startOfDay;
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(today.year - _maxYearsBack, today.month, today.day),
      lastDate: today,
    );
    if (picked != null) setState(() => _day = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final odometer = _odometer.text.trim();
    // Today keeps the current time, so entries of the same day stay in order;
    // an earlier day goes to noon.
    final doneAt = _day == widget.now.startOfDay
        ? widget.now
        : _day.add(const Duration(hours: 12));
    Navigator.of(context).pop<ServiceDraft>((
      kind: _kind,
      doneAt: doneAt,
      odometerKm: odometer.isEmpty ? null : int.parse(odometer),
      cost: ServiceValidation.parseCost(_cost.text),
      note: ServiceValidation.cleanNote(_note.text),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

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
            Text(l10n.serviceFormTitle, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final kind in ServiceKind.values)
                  ChoiceChip(
                    key: Key('serviceForm.kind.${kind.name}'),
                    avatar: Icon(serviceKindIcon(kind)),
                    label: Text(serviceKindLabel(l10n, kind)),
                    selected: kind == _kind,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _kind = kind),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const Key('serviceForm.date'),
              onPressed: _pickDay,
              icon: const Icon(Icons.event_outlined),
              label: Text(
                _day == widget.now.startOfDay
                    ? l10n.serviceFormToday
                    : formatServiceDate(_day, l10n),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('serviceForm.odometer'),
                    controller: _odometer,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: l10n.serviceFormOdometer,
                      suffixText: 'km',
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return null;
                      final km = int.tryParse(text);
                      return km != null && ServiceValidation.isValidOdometer(km)
                          ? null
                          : l10n.serviceFormOdometerInvalid;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    key: const Key('serviceForm.cost'),
                    controller: _cost,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                    ],
                    decoration: InputDecoration(
                      labelText: l10n.serviceFormCost,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return null;
                      final cost = ServiceValidation.parseCost(text);
                      return cost != null && ServiceValidation.isValidCost(cost)
                          ? null
                          : l10n.serviceFormCostInvalid;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('serviceForm.note'),
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              maxLength: ServiceRecord.maxNoteLength,
              decoration: InputDecoration(
                labelText: _kind == ServiceKind.other
                    ? l10n.serviceFormWhat
                    : l10n.serviceFormNote,
                hintText: l10n.serviceFormNoteHint,
                border: const OutlineInputBorder(),
              ),
              validator: (value) =>
                  _kind == ServiceKind.other &&
                      ServiceValidation.cleanNote(value) == null
                  ? l10n.serviceFormWhatEmpty
                  : null,
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('serviceForm.submit'),
              onPressed: _submit,
              child: Text(l10n.actionSave),
            ),
          ],
        ),
      ),
    );
  }
}
