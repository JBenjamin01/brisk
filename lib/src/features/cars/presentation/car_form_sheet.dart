import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/domain/car_look.dart';
import 'package:brisk/src/features/cars/domain/car_validation.dart';
import 'package:brisk/src/features/cars/presentation/car_look_labels.dart';
import 'package:brisk/src/features/cars/presentation/widgets/car_silhouette.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Values entered in [CarFormSheet].
typedef CarFormResult = ({
  String name,
  int intervalDays,
  CarType type,
  CarColor color,
});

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
  late CarType _type = widget.car?.type ?? Car.defaultType;
  late CarColor _color = widget.car?.color ?? Car.defaultColor;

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
      type: _type,
      color: _color,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isEditing = widget.car != null;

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
            Text(
              isEditing ? l10n.carFormEditTitle : l10n.carFormAddTitle,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: CarSilhouette(
                  key: ValueKey((_type, _color)),
                  type: _type,
                  color: _color,
                  width: 200,
                ),
              ),
            ),
            const SizedBox(height: 16),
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
            const SizedBox(height: 16),
            Text(l10n.carFormType, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final type in CarType.values)
                  ChoiceChip(
                    key: Key('carForm.type.${type.name}'),
                    label: Text(carTypeLabel(l10n, type)),
                    selected: type == _type,
                    onSelected: (_) => setState(() => _type = type),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(l10n.carFormColor, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final color in CarColor.values)
                  _ColorSwatch(
                    color: color,
                    selected: color == _color,
                    onTap: () => setState(() => _color = color),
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

class _ColorSwatch extends StatelessWidget {
  const new({required this.color, required this.selected, required this.onTap});

  final CarColor color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final paint = carPaint(color);
    final label = carColorLabel(context.l10n, color);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Tooltip(
        message: label,
        child: InkResponse(
          key: Key('carForm.color.${color.name}'),
          onTap: onTap,
          radius: 24,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 40,
            height: 40,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? scheme.primary : Colors.transparent,
                width: 2.5,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: paint,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: selected
                  ? Icon(
                      Icons.check,
                      size: 18,
                      color: paint.computeLuminance() > 0.5
                          ? Colors.black87
                          : Colors.white,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
