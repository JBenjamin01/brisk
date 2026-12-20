import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/domain/car_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

Car _car({String name = 'Car', int interval = 3, DateTime? last}) =>
    Car(id: name, name: name, intervalDays: interval, lastStartedAt: last);

void main() {
  final now = DateTime(2026, 6, 10, 14);

  group('CarSchedule', () {
    test('never-started car has no due date and is most urgent', () {
      final schedule = CarSchedule(_car(), now);

      expect(schedule.dueDate, isNull);
      expect(schedule.daysLeft, isNull);
      expect(schedule.urgency, CarUrgency.neverStarted);
      expect(schedule.urgency.needsAction, isTrue);
      expect(schedule.progress, 1);
    });

    test('due date is last start day plus interval, at midnight', () {
      final schedule = CarSchedule(
        _car(last: DateTime(2026, 6, 9, 22, 30)),
        now,
      );
      expect(schedule.dueDate, DateTime(2026, 6, 12));
      expect(schedule.daysLeft, 2);
      expect(schedule.urgency, CarUrgency.upcoming);
      expect(schedule.urgency.needsAction, isFalse);
    });

    test('is due today on the interval day regardless of hour', () {
      final startedLate = CarSchedule(
        _car(last: DateTime(2026, 6, 7, 23, 59)),
        now,
      );
      final startedEarly = CarSchedule(
        _car(last: DateTime(2026, 6, 7, 0, 1)),
        now,
      );

      expect(startedLate.urgency, CarUrgency.dueToday);
      expect(startedEarly.urgency, CarUrgency.dueToday);
      expect(startedLate.daysLeft, 0);
    });

    test('is overdue after the due day', () {
      final schedule = CarSchedule(_car(last: DateTime(2026, 6, 5, 9)), now);
      expect(schedule.daysLeft, -2);
      expect(schedule.urgency, CarUrgency.overdue);
    });

    test('daily interval: started today is due tomorrow', () {
      final schedule = CarSchedule(
        _car(interval: 1, last: DateTime(2026, 6, 10, 8)),
        now,
      );
      expect(schedule.daysLeft, 1);
    });

    test('progress grows with elapsed time and is clamped', () {
      expect(CarSchedule(_car(last: now), now).progress, 0);
      expect(
        CarSchedule(
          _car(interval: 2, last: now.subtract(const Duration(days: 1))),
          now,
        ).progress,
        closeTo(0.5, 0.001),
      );
      expect(
        CarSchedule(
          _car(last: now.subtract(const Duration(days: 9))),
          now,
        ).progress,
        1,
      );
      // A start recorded slightly in the future (clock skew) never goes negative.
      expect(
        CarSchedule(
          _car(last: now.add(const Duration(minutes: 5))),
          now,
        ).progress,
        0,
      );
    });

    test(
      'sorted orders never-started, overdue, today, upcoming, then by name',
      () {
        final cars = [
          _car(name: 'upcoming', last: DateTime(2026, 6, 10)),
          _car(name: 'today', last: DateTime(2026, 6, 7)),
          _car(name: 'never'),
          _car(name: 'b-overdue', last: DateTime(2026, 6, 6)),
          _car(name: 'A-overdue', last: DateTime(2026, 6, 6)),
          _car(name: 'very-overdue', last: DateTime(2026, 5)),
        ];

        final names = CarSchedule.sorted(
          cars,
          now,
        ).map((s) => s.car.name).toList();

        expect(names, [
          'never',
          'very-overdue',
          'A-overdue',
          'b-overdue',
          'today',
          'upcoming',
        ]);
      },
    );
  });
}
