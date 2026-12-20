/// Calendar-day helpers that ignore the time of day and daylight-saving shifts.
extension CalendarDay on DateTime {
  /// Midnight of this date in the same time zone.
  DateTime get startOfDay =>
      isUtc ? DateTime.utc(year, month, day) : DateTime(year, month, day);

  /// Whole calendar days from this date to [other]. Positive when [other] is later.
  int calendarDaysUntil(DateTime other) {
    final from = DateTime.utc(year, month, day);
    final to = DateTime.utc(other.year, other.month, other.day);
    return to.difference(from).inDays;
  }

  /// Same time of day shifted by [days] calendar days.
  DateTime addCalendarDays(int days) => isUtc
      ? DateTime.utc(
          year,
          month,
          day + days,
          hour,
          minute,
          second,
          millisecond,
          microsecond,
        )
      : DateTime(
          year,
          month,
          day + days,
          hour,
          minute,
          second,
          millisecond,
          microsecond,
        );
}
