import 'package:brisk/src/core/calendar.dart';
import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/domain/car_schedule.dart';
import 'package:brisk/src/features/maintenance/domain/service_plan.dart';
import 'package:brisk/src/features/reminders/domain/planned_reminder.dart';
import 'package:brisk/src/features/reminders/domain/reminder_settings.dart';

/// Decides which notifications should be scheduled, as a pure function of
/// the cars, the device settings and the current time.
///
/// For every car it plans one reminder per day, starting on the first day
/// that needs action (the due day, or today for an overdue or never-started
/// car) and covering [daysAhead] more days, so reminders keep coming even if
/// the app is not opened for a while. Only moments after `now` are planned:
/// a reminder whose time already passed today is not repeated, since the
/// home screen already shows the car as pending.
///
/// With [ReminderSettings.dayBefore], a car due on a later day also gets a
/// heads-up the day before.
///
/// A snoozed car ("remind me in 1 hour") gets one extra reminder at the
/// snooze time, as long as it still needs starting by then: starting it, here
/// or on another phone, drops the snooze.
///
/// A maintenance plan gets one reminder on the day it comes due by date. Once
/// that day has passed the car detail shows it as due; it is not repeated.
final class ReminderPlanner {
  const new({this.daysAhead = 3});

  /// Extra days planned after the first one.
  final int daysAhead;

  List<PlannedReminder> plan(
    Iterable<Car> cars, {
    required DateTime now,
    required ReminderSettings settings,
    Map<String, DateTime> snoozes = const {},
    Iterable<ServiceDue> services = const [],
  }) {
    if (!settings.enabled) return const [];
    final today = now.startOfDay;
    final carNames = {for (final car in cars) car.id: car.name};

    final reminders = <PlannedReminder>[];
    for (final car in cars) {
      final due = CarSchedule(car, now).dueDate;
      final first = due == null || due.isBefore(today) ? today : due;

      if (settings.dayBefore && due != null && due.isAfter(today)) {
        final dayBefore = due.addCalendarDays(-1);
        final fireAt = settings.on(dayBefore);
        if (fireAt.isAfter(now)) {
          reminders.add(
            PlannedReminder(
              id: reminderId(car.id, dayBefore),
              carId: car.id,
              carName: car.name,
              fireAt: fireAt,
              kind: ReminderKind.upcoming,
            ),
          );
        }
      }
      for (var offset = 0; offset <= daysAhead; offset++) {
        final day = first.addCalendarDays(offset);
        final fireAt = settings.on(day);
        if (!fireAt.isAfter(now)) continue;

        final daysOverdue = due == null ? 0 : due.calendarDaysUntil(day);
        reminders.add(
          PlannedReminder(
            id: reminderId(car.id, day),
            carId: car.id,
            carName: car.name,
            fireAt: fireAt,
            kind: daysOverdue > 0 ? ReminderKind.overdue : ReminderKind.due,
            daysOverdue: daysOverdue,
          ),
        );
      }

      final snoozedUntil = snoozes[car.id];
      if (snoozedUntil == null || !snoozedUntil.isAfter(now)) continue;
      final snoozeDay = snoozedUntil.startOfDay;
      if (due != null && due.isAfter(snoozeDay)) continue;
      final daysOverdue = due == null ? 0 : due.calendarDaysUntil(snoozeDay);
      reminders.add(
        PlannedReminder(
          id: snoozeId(car.id),
          carId: car.id,
          carName: car.name,
          fireAt: snoozedUntil,
          kind: daysOverdue > 0 ? ReminderKind.overdue : ReminderKind.due,
          daysOverdue: daysOverdue,
        ),
      );
    }
    for (final due in services) {
      final carName = carNames[due.carId];
      final fireAt = settings.on(due.dueDate);
      if (carName == null || !fireAt.isAfter(now)) continue;
      reminders.add(
        PlannedReminder(
          id: serviceId(due.carId, due.kind.name, due.dueDate),
          carId: due.carId,
          carName: carName,
          fireAt: fireAt,
          kind: ReminderKind.service,
          service: due.kind,
        ),
      );
    }
    return reminders..sort((a, b) => a.fireAt.compareTo(b.fireAt));
  }

  /// Notification id for [carId] on [day]: a 31-bit FNV-1a hash, stable
  /// across app runs (unlike `String.hashCode`).
  static int reminderId(String carId, DateTime day) => _hash(
    '$carId|${day.year}-${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}',
  );

  /// Notification id of the snoozed reminder of [carId]; snoozing again
  /// replaces it.
  static int snoozeId(String carId) => _hash('$carId|snooze');

  /// Notification id of the [kind] maintenance of [carId] due on [day].
  static int serviceId(String carId, String kind, DateTime day) =>
      _hash('$carId|service|$kind|${day.year}-${day.month}-${day.day}');

  static int _hash(String key) {
    var hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }
}
