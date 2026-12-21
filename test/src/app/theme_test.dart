import 'package:brisk/src/app/theme.dart';
import 'package:brisk/src/features/cars/domain/car_schedule.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('BriskTheme', () {
    test('light and dark themes carry urgency colors', () {
      expect(
        BriskTheme.light().extension<UrgencyColors>(),
        UrgencyColors.light,
      );
      expect(BriskTheme.dark().extension<UrgencyColors>(), UrgencyColors.dark);
      expect(BriskTheme.dark().colorScheme.brightness, Brightness.dark);
    });
  });

  group('UrgencyColors', () {
    const colors = UrgencyColors.light;

    test('maps urgency to color', () {
      expect(colors.of(CarUrgency.neverStarted), colors.overdue);
      expect(colors.of(CarUrgency.overdue), colors.overdue);
      expect(colors.of(CarUrgency.dueToday), colors.dueToday);
      expect(colors.of(CarUrgency.upcoming), colors.upcoming);
    });

    test('copyWith and lerp', () {
      const red = Color(0xFFFF0000);
      expect(colors.copyWith(upcoming: red).upcoming, red);
      expect(colors.copyWith().overdue, colors.overdue);
      expect(colors.lerp(null, 0.5), colors);
      expect(
        colors.lerp(UrgencyColors.dark, 1).overdue,
        UrgencyColors.dark.overdue,
      );
    });

    testWidgets('context extension falls back to light colors', (tester) async {
      late UrgencyColors resolved;
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            resolved = context.urgencyColors;
            return const SizedBox();
          },
        ),
      );
      expect(resolved, UrgencyColors.light);
    });
  });
}
