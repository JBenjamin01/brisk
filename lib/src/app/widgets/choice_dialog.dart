import 'package:material_ui/material_ui.dart';

/// Asks the user to pick one of [options] (value → label), with [current]
/// selected. Returns `null` when dismissed.
Future<T?> showChoiceDialog<T>(
  BuildContext context, {
  required String title,
  required T current,
  required Map<T, String> options,
}) => showDialog<T>(
  context: context,
  builder: (context) => SimpleDialog(
    title: Text(title),
    children: [
      RadioGroup<T>(
        groupValue: current,
        onChanged: (value) => Navigator.pop(context, value),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final MapEntry(:key, :value) in options.entries)
              RadioListTile<T>(value: key, title: Text(value)),
          ],
        ),
      ),
    ],
  ),
);
