import 'package:brisk/src/core/calendar.dart';
import 'package:brisk/src/core/clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CalendarDay', () {
    test('startOfDay drops the time of day', () {
      expect(DateTime(2026, 3, 9, 23, 59).startOfDay, DateTime(2026, 3, 9));
      expect(DateTime.utc(2026, 3, 9, 5).startOfDay, DateTime.utc(2026, 3, 9));
    });

    test('calendarDaysUntil counts calendar days, not 24h periods', () {
      final lateNight = DateTime(2026, 1, 1, 23, 50);
      final earlyMorning = DateTime(2026, 1, 2, 0, 10);

      expect(lateNight.calendarDaysUntil(earlyMorning), 1);
      expect(earlyMorning.calendarDaysUntil(lateNight), -1);
      expect(lateNight.calendarDaysUntil(lateNight), 0);
    });

    test('calendarDaysUntil works across months and years', () {
      expect(DateTime(2026, 12, 30).calendarDaysUntil(DateTime(2027, 1, 2)), 3);
      expect(DateTime(2028, 2, 28).calendarDaysUntil(DateTime(2028, 3)), 2);
    });

    test('addCalendarDays keeps the time and rolls over months', () {
      expect(
        DateTime(2026, 1, 30, 8, 15).addCalendarDays(3),
        DateTime(2026, 2, 2, 8, 15),
      );
      expect(
        DateTime.utc(2026).addCalendarDays(-1),
        DateTime.utc(2025, 12, 31),
      );
    });
  });

  group('FixedClock', () {
    test('returns the configured time and can advance', () {
      final clock = FixedClock(DateTime(2026, 5, 1, 10));
      expect(clock.now(), DateTime(2026, 5, 1, 10));

      clock.advance(const Duration(hours: 3));
      expect(clock.now(), DateTime(2026, 5, 1, 13));
    });

    test('SystemClock returns the current time', () {
      final before = DateTime.now();
      final now = const SystemClock().now();
      expect(now.isBefore(before), isFalse);
    });
  });
}
