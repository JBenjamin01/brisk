import 'package:brisk/src/features/maintenance/presentation/elapsed.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final now = DateTime(2026, 6, 10, 14);

  test('uses days, then months, then years', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('es'));
    String ago(DateTime moment) => formatElapsed(moment, now, l10n);

    expect(ago(DateTime(2026, 6, 10, 8)), 'Hoy');
    expect(ago(DateTime(2026, 6, 9, 20)), 'Ayer');
    expect(ago(DateTime(2026, 5, 20)), 'Hace 21 días');
    expect(ago(DateTime(2026, 5, 9)), 'Hace 1 mes');
    expect(ago(DateTime(2026, 3, 11)), 'Hace 2 meses');
    expect(ago(DateTime(2025, 6, 11)), 'Hace 11 meses');
    expect(ago(DateTime(2025, 6, 10)), 'Hace 1 año');
    expect(ago(DateTime(2023, 1, 5)), 'Hace 3 años');
  });
}
