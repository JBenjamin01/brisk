import 'package:brisk/src/core/calendar.dart';
import 'package:brisk/src/l10n/l10n.dart';

/// "Today", "3 days ago", "2 months ago", "1 year ago": how long since
/// [moment], in the unit a person would use.
String formatElapsed(DateTime moment, DateTime now, AppLocalizations l10n) {
  final days = moment.calendarDaysUntil(now);
  if (days <= 0) return l10n.elapsedToday;
  if (days < 30) return l10n.elapsedDays(days);
  final months =
      (now.year - moment.year) * 12 +
      now.month -
      moment.month -
      (now.day < moment.day ? 1 : 0);
  if (months < 12) return l10n.elapsedMonths(months < 1 ? 1 : months);
  return l10n.elapsedYears(months ~/ 12);
}
