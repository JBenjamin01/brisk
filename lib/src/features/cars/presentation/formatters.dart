import 'package:brisk/src/core/calendar.dart';
import 'package:brisk/src/features/cars/domain/car_schedule.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:intl/intl.dart';

/// User-facing text for cars, shared by the list and detail screens.
extension CarScheduleText on CarSchedule {
  String statusText(AppLocalizations l10n) => switch (urgency) {
    CarUrgency.neverStarted => l10n.urgencyNeverStarted,
    CarUrgency.overdue => l10n.urgencyOverdue(-daysLeft!),
    CarUrgency.dueToday => l10n.urgencyDueToday,
    CarUrgency.upcoming => l10n.urgencyDaysLeft(daysLeft!),
  };
}

/// "Today, 9:15", "Yesterday, 18:00" or "Mon, Jun 3, 9:15".
String formatMoment(DateTime moment, DateTime now, AppLocalizations l10n) {
  final locale = l10n.localeName;
  final time = DateFormat.jm(locale).format(moment);
  return switch (moment.calendarDaysUntil(now)) {
    0 => l10n.momentToday(time),
    1 => l10n.momentYesterday(time),
    _ => '${DateFormat.MMMEd(locale).format(moment)}, $time',
  };
}
