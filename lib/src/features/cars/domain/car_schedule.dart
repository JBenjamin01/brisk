import 'package:brisk/src/core/calendar.dart';
import 'package:brisk/src/features/cars/domain/car.dart';
import 'package:meta/meta.dart';

enum CarUrgency {
  /// Never started — treated as the most urgent state.
  neverStarted,

  /// The due date has passed.
  overdue,

  /// Due today.
  dueToday,

  /// Due on a later day.
  upcoming;

  bool get needsAction => this != upcoming;
}

/// Schedule of a [car] as seen at a given moment `now`.
///
/// All comparisons are made on local calendar days: a car started at 23:50
/// with a 3-day interval is due three calendar days later, at any hour.
@immutable
final class CarSchedule {
  new(this.car, DateTime now) : today = now.startOfDay, _now = now;

  final Car car;
  final DateTime today;
  final DateTime _now;

  /// Midnight of the day the next start is due, or `null` if never started.
  DateTime? get dueDate =>
      car.lastStartedAt?.startOfDay.addCalendarDays(car.intervalDays);

  /// Days until the due date: positive ahead, 0 today, negative when overdue.
  /// `null` when the car was never started.
  int? get daysLeft {
    final due = dueDate;
    return due == null ? null : today.calendarDaysUntil(due);
  }

  CarUrgency get urgency {
    final days = daysLeft;
    if (days == null) return CarUrgency.neverStarted;
    if (days < 0) return CarUrgency.overdue;
    if (days == 0) return CarUrgency.dueToday;
    return CarUrgency.upcoming;
  }

  /// Fraction of the interval already elapsed, clamped to `0..1`.
  /// Never-started cars report 1.
  double get progress {
    final last = car.lastStartedAt;
    if (last == null) return 1;
    final elapsed = _now.difference(last).inMinutes;
    final total = car.intervalDays * Duration.minutesPerDay;
    return (elapsed / total).clamp(0, 1).toDouble();
  }

  /// Orders schedules from most to least urgent; ties are broken by name.
  static int compareByUrgency(CarSchedule a, CarSchedule b) {
    final byDays = _sortKey(a).compareTo(_sortKey(b));
    if (byDays != 0) return byDays;
    return a.car.name.toLowerCase().compareTo(b.car.name.toLowerCase());
  }

  /// Never-started cars sort before any overdue car.
  static const _neverStartedKey = -0x80000000;

  static int _sortKey(CarSchedule s) => s.daysLeft ?? _neverStartedKey;

  /// Schedules for [cars] at [now], most urgent first.
  static List<CarSchedule> sorted(Iterable<Car> cars, DateTime now) =>
      [for (final car in cars) CarSchedule(car, now)]..sort(compareByUrgency);
}
