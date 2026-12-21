import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/domain/car_validation.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Values entered in [CarFormSheet].
typedef CarFormResult = ({String name, int intervalDays});

/// Bottom sheet to add a car or edit an existing one.
///
/// Returns the entered values, or `null` when dismissed.
Future<CarFormResult?> showCarFormSheet(BuildContext context, {Car? car}) {
  return showModalBottomSheet<CarFormResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => CarFormSheet(car: car),
  );
}

class CarFormSheet extends StatefulWidget {
  const new({this.car, super.key});

  /// Car being edited; `null` to add a new one.
  final Car? car;

  @override
  State<CarFormSheet> createState() => _CarFormSheetState();
}

class _CarFormSheetState extends State<CarFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.car?.name);
  late final _interval = TextEditingController(
    text: '${widget.car?.intervalDays ?? Car.defaultIntervalDays}',
  );

  @override
  void dispose() {
    _name.dispose();
    _interval.dispose();
    super.dispose();
  }

  void _step(int delta) {
    final current = int.tryParse(_interval.text) ?? Car.defaultIntervalDays;
    final next = (current + delta).clamp(
      Car.minIntervalDays,
      Car.maxIntervalDays,
    );
    setState(() => _interval.text = '$next');
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop<CarFormResult>((
      name: CarValidation.normalizeName(_name.text),
      intervalDays: int.parse(_interval.text.trim()),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isEditing = widget.car != null;

    return Padding(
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
            Text(
              isEditing ? l10n.carFormEditTitle : l10n.carFormAddTitle,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('carForm.name'),
              controller: _name,
              autofocus: !isEditing,
              textCapitalization: TextCapitalization.sentences,
              maxLength: Car.maxNameLength,
              decoration: InputDecoration(
                labelText: l10n.carFormName,
                hintText: l10n.carFormNameHint,
                border: const OutlineInputBorder(),
              ),
              validator: (value) =>
                  switch (CarValidation.validateName(value ?? '')) {
                    CarNameError.empty => l10n.carFormNameEmpty,
                    CarNameError.tooLong => l10n.carFormNameTooLong(
                      Car.maxNameLength,
                    ),
                    null => null,
                  },
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('carForm.interval'),
                    controller: _interval,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: l10n.carFormInterval,
                      suffixText: l10n.badgeDays(
                        int.tryParse(_interval.text) ?? 2,
                      ),
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                    onFieldSubmitted: (_) => _submit(),
                    validator: (value) =>
                        switch (CarValidation.validateInterval(value ?? '')) {
                          IntervalError.notANumber ||
                          IntervalError.outOfRange =>
                            l10n.carFormIntervalInvalid(
                              Car.minIntervalDays,
                              Car.maxIntervalDays,
                            ),
                          null => null,
                        },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: l10n.carFormIntervalLess,
                  onPressed: () => _step(-1),
                  icon: const Icon(Icons.remove),
                ),
                const SizedBox(width: 4),
                IconButton.filledTonal(
                  tooltip: l10n.carFormIntervalMore,
                  onPressed: () => _step(1),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: const Key('carForm.submit'),
              onPressed: _submit,
              child: Text(isEditing ? l10n.actionSave : l10n.actionAddCar),
            ),
          ],
        ),
      ),
    );
  }
}
