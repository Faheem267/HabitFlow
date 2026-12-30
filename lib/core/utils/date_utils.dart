/// Local calendar date helpers used for habit completion tracking.
///
/// All completion dates are normalized to local midnight so that comparisons
/// never depend on the time of day or UTC offsets.
class AppDateUtils {
  const AppDateUtils._();

  static DateTime normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  static bool isSameCalendarDay(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  static String getDateKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}'
        '-${date.month.toString().padLeft(2, '0')}'
        '-${date.day.toString().padLeft(2, '0')}';
  }

  /// Returns the Monday of the ISO week containing [date] at local midnight.
  static DateTime startOfIsoWeek(DateTime date) {
    final normalized = normalizeDate(date);
    return normalized.subtract(Duration(days: normalized.weekday - 1));
  }

  static bool isSameIsoWeek(DateTime first, DateTime second) {
    return getIsoWeekKey(first) == getIsoWeekKey(second);
  }

  /// ISO 8601 week key in the form `<isoYear>-W<weekNumber>`.
  ///
  /// Uses the Thursday rule: the ISO week belongs to the year containing its
  /// Thursday, which handles year boundaries correctly.
  static String getIsoWeekKey(DateTime date) {
    final normalized = normalizeDate(date);
    final thursday = normalized.add(Duration(days: 4 - normalized.weekday));
    final isoYear = thursday.year;
    final weekStart = startOfIsoWeek(thursday);
    final firstWeekStart = _startOfFirstIsoWeek(isoYear);
    final weekNumber = ((weekStart.difference(firstWeekStart).inDays) ~/ 7) + 1;
    return '$isoYear-W${weekNumber.toString().padLeft(2, '0')}';
  }

  /// Returns the Monday of week [weekNumber] in ISO week-based [isoYear].
  static DateTime startOfIsoWeekYearWeek(int isoYear, int weekNumber) {
    return _startOfFirstIsoWeek(
      isoYear,
    ).add(Duration(days: (weekNumber - 1) * 7));
  }

  static DateTime _startOfFirstIsoWeek(int isoYear) {
    final january4 = DateTime(isoYear, 1, 4);
    return startOfIsoWeek(january4);
  }

  /// First day of the month containing [date] at local midnight.
  static DateTime startOfMonth(DateTime date) {
    return DateTime(date.year, date.month);
  }

  /// Last day of the month containing [date] at local midnight.
  static DateTime endOfMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0);
  }

  /// First day of the month [months] away from [date]'s month.
  /// Handles year boundaries safely.
  static DateTime monthStartOffset(DateTime date, int months) {
    return DateTime(date.year, date.month + months);
  }

  /// Number of local calendar days in the inclusive range [start]..[end].
  static int daysInclusive(DateTime start, DateTime end) {
    final first = normalizeDate(start);
    final last = normalizeDate(end);
    if (last.isBefore(first)) return 0;
    return last.difference(first).inDays + 1;
  }
}
