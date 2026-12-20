import 'package:brisk/src/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('AppLocalizations', () {
    test('supports Spanish first, then English', () {
      expect(briskLocales.first.languageCode, 'es');
      expect(
        AppLocalizations.supportedLocales.map((l) => l.languageCode),
        containsAll(briskLocales.map((l) => l.languageCode)),
      );
    });

    test('Spanish plurals', () async {
      final es = await AppLocalizations.delegate.load(const Locale('es'));
      expect(es.urgencyDaysLeft(1), 'Toca mañana');
      expect(es.urgencyDaysLeft(4), 'Toca en 4 días');
      expect(es.urgencyOverdue(1), '1 día de atraso');
      expect(es.urgencyOverdue(3), '3 días de atraso');
    });

    test('English plurals', () async {
      final en = await AppLocalizations.delegate.load(const Locale('en'));
      expect(en.urgencyDaysLeft(1), 'Due tomorrow');
      expect(en.urgencyDaysLeft(2), 'Due in 2 days');
      expect(en.urgencyOverdue(1), '1 day overdue');
      expect(en.urgencyOverdue(5), '5 days overdue');
    });
  });
}
