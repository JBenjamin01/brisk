import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/domain/car_schedule.dart';
import 'package:brisk/src/features/cars/presentation/formatters.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppLocalizations es;
  final now = DateTime(2026, 6, 10, 14);

  setUpAll(() async {
    await initializeDateFormatting('es');
    es = await AppLocalizations.delegate.load(const Locale('es'));
  });

  group('formatMoment', () {
    test('today and yesterday are relative', () {
      expect(
        formatMoment(DateTime(2026, 6, 10, 9, 5), now, es),
        startsWith('Hoy, '),
      );
      expect(
        formatMoment(DateTime(2026, 6, 9, 18), now, es),
        startsWith('Ayer, '),
      );
    });

    test('older dates show the day', () {
      final text = formatMoment(DateTime(2026, 6, 3, 9), now, es);
      expect(text, contains('3'));
      expect(text, isNot(startsWith('Hoy')));
    });
  });

  group('statusText', () {
    String status(DateTime? last) => CarSchedule(
      Car(id: 'c', name: 'C', intervalDays: 3, lastStartedAt: last),
      now,
    ).statusText(es);

    test('covers every urgency', () {
      expect(status(null), 'Nunca encendido');
      expect(status(DateTime(2026, 6, 6)), '1 día de atraso');
      expect(status(DateTime(2026, 6, 7)), 'Toca hoy');
      expect(status(DateTime(2026, 6, 8)), 'Toca mañana');
      expect(status(DateTime(2026, 6, 9)), 'Toca en 2 días');
    });
  });
}
