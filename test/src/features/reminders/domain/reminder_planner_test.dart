import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:brisk/src/features/reminders/domain/planned_reminder.dart';
import 'package:brisk/src/features/reminders/domain/reminder_planner.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const planner = ReminderPlanner();
  const settings = ReminderSettings.defaults;

  // Wednesday 10 June 2026, 07:00: before the 08:00 reminder time.
  final morning = DateTime(2026, 6, 10, 7);
  // Same day, 09:00: after the reminder time.
  final later = DateTime(2026, 6, 10, 9);

  Car car({String id = 'c1', int interval = 3, DateTime? last}) => Car(
    id: id,
    name: 'Camioneta',
    intervalDays: interval,
    lastStartedAt: last,
  );

  List<DateTime> times(List<PlannedReminder> plan) =>
      plan.map((r) => r.fireAt).toList();

  test('plans the due day and the following days of an upcoming car', () {
    final plan = planner.plan(
      [car(last: DateTime(2026, 6, 9, 18))],
      now: morning,
      settings: settings,
    );

    expect(times(plan), [
      DateTime(2026, 6, 12, 8),
      DateTime(2026, 6, 13, 8),
      DateTime(2026, 6, 14, 8),
      DateTime(2026, 6, 15, 8),
    ]);
    expect(plan.first.kind, ReminderKind.due);
    expect(plan.first.daysOverdue, 0);
    expect(plan[1].kind, ReminderKind.overdue);
    expect(plan[1].daysOverdue, 1);
    expect(plan.last.daysOverdue, 3);
  });

  test('a car due today is reminded today when the time is still ahead', () {
    final plan = planner.plan(
      [car(last: DateTime(2026, 6, 7, 12))],
      now: morning,
      settings: settings,
    );

    expect(plan.first.fireAt, DateTime(2026, 6, 10, 8));
    expect(plan.first.kind, ReminderKind.due);
  });

  test('a reminder whose time already passed is not repeated', () {
    final plan = planner.plan(
      [car(last: DateTime(2026, 6, 7, 12))],
      now: later,
      settings: settings,
    );

    expect(plan.first.fireAt, DateTime(2026, 6, 11, 8));
    expect(plan.first.kind, ReminderKind.overdue);
    expect(plan, hasLength(3));
  });

  test('an overdue car keeps being reminded from today on', () {
    final plan = planner.plan(
      [car(last: DateTime(2026, 6))],
      now: morning,
      settings: settings,
    );

    expect(plan.first.fireAt, DateTime(2026, 6, 10, 8));
    expect(plan.first.kind, ReminderKind.overdue);
    expect(plan.first.daysOverdue, 6);
    expect(plan, hasLength(4));
  });

  test('a never-started car is reminded as due', () {
    final plan = planner.plan([car()], now: morning, settings: settings);

    expect(plan.first.fireAt, DateTime(2026, 6, 10, 8));
    expect(plan.every((r) => r.kind == ReminderKind.due), isTrue);
  });

  test('uses the configured time of day', () {
    final plan = planner.plan(
      [car(last: DateTime(2026, 6, 9))],
      now: morning,
      settings: const ReminderSettings(hour: 19, minute: 30),
    );

    expect(plan.first.fireAt, DateTime(2026, 6, 12, 19, 30));
  });

  test('plans nothing when reminders are disabled', () {
    final plan = planner.plan(
      [car()],
      now: morning,
      settings: const ReminderSettings(enabled: false),
    );

    expect(plan, isEmpty);
  });

  test('merges cars in chronological order', () {
    final plan = planner.plan(
      [
        car(id: 'late', last: DateTime(2026, 6, 9)),
        car(id: 'soon', last: DateTime(2026, 6, 8), interval: 2),
      ],
      now: morning,
      settings: settings,
    );

    expect(plan.first.carId, 'soon');
    expect(times(plan), orderedEquals([...times(plan)]..sort()));
  });

  test('crosses month boundaries', () {
    final plan = planner.plan(
      [car(last: DateTime(2026, 6, 29), interval: 2)],
      now: DateTime(2026, 6, 30, 7),
      settings: settings,
    );

    expect(plan.first.fireAt, DateTime(2026, 7, 1, 8));
  });

  group('day before', () {
    const withDayBefore = ReminderSettings(dayBefore: true);

    test('adds a heads-up the day before the due day', () {
      // Due on Friday 12 June.
      final plan = planner.plan(
        [car(last: DateTime(2026, 6, 9, 18))],
        now: morning,
        settings: withDayBefore,
      );

      expect(plan.first.fireAt, DateTime(2026, 6, 11, 8));
      expect(plan.first.kind, ReminderKind.upcoming);
      expect(plan[1].fireAt, DateTime(2026, 6, 12, 8));
      expect(plan[1].kind, ReminderKind.due);
      expect(plan.map((r) => r.id).toSet(), hasLength(plan.length));
    });

    test('a car due tomorrow gets the heads-up today', () {
      final plan = planner.plan(
        [car(last: DateTime(2026, 6, 8, 18))],
        now: morning,
        settings: withDayBefore,
      );

      expect(plan.first.fireAt, DateTime(2026, 6, 10, 8));
      expect(plan.first.kind, ReminderKind.upcoming);
    });

    test('is skipped once its time has passed', () {
      final plan = planner.plan(
        [car(last: DateTime(2026, 6, 8, 18))],
        now: later,
        settings: withDayBefore,
      );

      expect(plan.map((r) => r.kind), isNot(contains(ReminderKind.upcoming)));
    });

    test('not for cars that are due or overdue', () {
      final plan = planner.plan(
        [car(last: DateTime(2026, 6, 7, 12)), car(id: 'c2')],
        now: morning,
        settings: withDayBefore,
      );

      expect(plan.map((r) => r.kind), isNot(contains(ReminderKind.upcoming)));
    });

    test('is off by default', () {
      final plan = planner.plan(
        [car(last: DateTime(2026, 6, 9, 18))],
        now: morning,
        settings: settings,
      );

      expect(plan.map((r) => r.kind), isNot(contains(ReminderKind.upcoming)));
    });
  });

  group('snoozes', () {
    // Due today, the 08:00 reminder already fired; snoozed until 10:00.
    final dueToday = car(last: DateTime(2026, 6, 7, 12));
    final tenOClock = DateTime(2026, 6, 10, 10);

    test('adds a reminder at the snooze time', () {
      final plan = planner.plan(
        [dueToday],
        now: later,
        settings: settings,
        snoozes: {'c1': tenOClock},
      );

      final snoozed = plan.first;
      expect(snoozed.fireAt, tenOClock);
      expect(snoozed.id, ReminderPlanner.snoozeId('c1'));
      expect(snoozed.kind, ReminderKind.due);
      expect(plan.map((r) => r.id).toSet(), hasLength(plan.length));
    });

    test('keeps the overdue count of the snooze day', () {
      final plan = planner.plan(
        [car(last: DateTime(2026, 6, 5, 12))],
        now: later,
        settings: settings,
        snoozes: {'c1': tenOClock},
      );

      expect(plan.first.kind, ReminderKind.overdue);
      expect(plan.first.daysOverdue, 2);
    });

    test('is dropped once the car has been started', () {
      final plan = planner.plan(
        [car(last: DateTime(2026, 6, 10, 9))],
        now: later,
        settings: settings,
        snoozes: {'c1': tenOClock},
      );

      expect(plan.map((r) => r.fireAt), isNot(contains(tenOClock)));
    });

    test('ignores snoozes in the past and of other cars', () {
      final plan = planner.plan(
        [dueToday],
        now: later,
        settings: settings,
        snoozes: {'c1': DateTime(2026, 6, 10, 8, 30), 'other': tenOClock},
      );

      expect(plan.map((r) => r.fireAt), isNot(contains(tenOClock)));
      expect(plan.first.fireAt, DateTime(2026, 6, 11, 8));
    });

    test('is not planned when reminders are disabled', () {
      final plan = planner.plan(
        [dueToday],
        now: later,
        settings: const ReminderSettings(enabled: false),
        snoozes: {'c1': tenOClock},
      );

      expect(plan, isEmpty);
    });
  });

  group('reminderId', () {
    test('is stable for the same car and day', () {
      expect(
        ReminderPlanner.reminderId('c1', DateTime(2026, 6, 10, 8)),
        ReminderPlanner.reminderId('c1', DateTime(2026, 6, 10, 23)),
      );
    });

    test('differs between days and cars', () {
      final ids = {
        for (var day = 1; day <= 30; day++)
          for (final car in ['a', 'b', 'c'])
            ReminderPlanner.reminderId(car, DateTime(2026, 6, day)),
      };
      expect(ids, hasLength(90));
    });

    test('is a non-negative 31-bit integer', () {
      final id = ReminderPlanner.reminderId('xyz', DateTime(2026));
      expect(id, inInclusiveRange(0, 0x7fffffff));
    });
  });

  group('maintenance', () {
    final started = car(last: DateTime(2026, 6, 9, 18));

    test('reminds once, at the reminder time of the due day', () {
      final plan = planner.plan(
        [started],
        now: morning,
        settings: settings,
        services: [
          (carId: 'c1', kind: ServiceKind.oil, dueDate: DateTime(2026, 6, 20)),
        ],
      );

      final service = plan.where((r) => r.kind == ReminderKind.service);
      expect(service.single.fireAt, DateTime(2026, 6, 20, 8));
      expect(service.single.service, ServiceKind.oil);
      expect(service.single.carName, 'Camioneta');
      expect(
        service.single.id,
        ReminderPlanner.serviceId('c1', 'oil', DateTime(2026, 6, 20)),
      );
    });

    test('a due day that passed, or of a deleted car, is not reminded', () {
      final plan = planner.plan(
        [started],
        now: later,
        settings: settings,
        services: [
          (carId: 'c1', kind: ServiceKind.oil, dueDate: DateTime(2026, 6, 10)),
          (carId: 'c1', kind: ServiceKind.tires, dueDate: DateTime(2026, 5, 2)),
          (carId: 'gone', kind: ServiceKind.oil, dueDate: DateTime(2026, 7, 2)),
        ],
      );

      expect(plan.where((r) => r.kind == ReminderKind.service), isEmpty);
    });

    test('nothing when reminders are off', () {
      final plan = planner.plan(
        [started],
        now: morning,
        settings: settings.copyWith(enabled: false),
        services: [
          (carId: 'c1', kind: ServiceKind.oil, dueDate: DateTime(2026, 6, 20)),
        ],
      );
      expect(plan, isEmpty);
    });
  });
}
