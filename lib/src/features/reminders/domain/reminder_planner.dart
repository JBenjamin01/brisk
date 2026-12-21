import 'package:brisk/src/core/calendar.dart';
import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:brisk/src/features/cars/domain/car_schedule.dart';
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
final class ReminderPlanner {
  const new({this.daysAhead = 3});

  /// Extra days planned after the first one.
  final int daysAhead;

  List<PlannedReminder> plan(
    Iterable<Car> cars, {
    required DateTime now,
    required ReminderSettings settings,
  }) {
    if (!settings.enabled) return const [];
    final today = now.startOfDay;

    final reminders = <PlannedReminder>[];
    for (final car in cars) {
      final due = CarSchedule(car, now).dueDate;
      final first = due == null || due.isBefore(today) ? today : due;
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
    }
    return reminders..sort((a, b) => a.fireAt.compareTo(b.fireAt));
  }

  /// Notification id for [carId] on [day]: a 31-bit FNV-1a hash, stable
  /// across app runs (unlike `String.hashCode`).
  static int reminderId(String carId, DateTime day) {
    final key =
        '$carId|${day.year}-${day.month.toString().padLeft(2, '0')}-'
        '${day.day.toString().padLeft(2, '0')}';
    var hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }
}
