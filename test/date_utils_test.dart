library;

import 'package:flutter_test/flutter_test.dart';

import 'package:habitflow/core/utils/date_utils.dart';

void main() {
  test('normalizeDate strips time components', () {
    final normalized = AppDateUtils.normalizeDate(
      DateTime(2026, 12, 24, 23, 59, 59, 999),
    );
    expect(normalized, DateTime(2026, 12, 24));
    expect(normalized.hour, 0);
    expect(normalized.minute, 0);
  });

  test('isSameCalendarDay ignores time of day and timezone offsets', () {
    final local = DateTime(2026, 12, 24, 0, 30);
    final late = DateTime(2026, 12, 24, 23, 45);
    final utc = DateTime.utc(2026, 12, 24, 12);

    expect(AppDateUtils.isSameCalendarDay(local, late), isTrue);
    expect(AppDateUtils.isSameCalendarDay(local, utc), isTrue);
    expect(
      AppDateUtils.isSameCalendarDay(local, DateTime(2026, 12, 25)),
      isFalse,
    );
  });

  test('getDateKey handles month and year boundaries', () {
    expect(AppDateUtils.getDateKey(DateTime(2026, 1, 5, 18)), '2026-01-05');
    expect(AppDateUtils.getDateKey(DateTime(2026, 12, 31)), '2026-12-31');
  });

  test('getIsoWeekKey handles ISO year boundaries', () {
    // 2026-12-31 is Thursday of ISO week 2026-W53.
    expect(AppDateUtils.getIsoWeekKey(DateTime(2026, 12, 31)), '2026-W53');
    // 2027-01-01 is Friday of the same ISO week.
    expect(AppDateUtils.getIsoWeekKey(DateTime(2027, 1, 1)), '2026-W53');
    // 2027-01-04 is Monday of 2027-W01.
    expect(AppDateUtils.getIsoWeekKey(DateTime(2027, 1, 4)), '2027-W01');
    // 2020-12-31 is Thursday of 2020-W53.
    expect(AppDateUtils.getIsoWeekKey(DateTime(2020, 12, 31)), '2020-W53');
    // 2019-12-30 is Monday of 2020-W01.
    expect(AppDateUtils.getIsoWeekKey(DateTime(2019, 12, 30)), '2020-W01');
  });

  test('startOfIsoWeek returns local Monday at midnight', () {
    expect(
      AppDateUtils.startOfIsoWeek(DateTime(2026, 12, 27, 15, 20)),
      DateTime(2026, 12, 21),
    );
    expect(
      AppDateUtils.startOfIsoWeek(DateTime(2026, 12, 28, 8)),
      DateTime(2026, 12, 28),
    );
  });

  test('isSameIsoWeek treats all days in a week equally', () {
    expect(
      AppDateUtils.isSameIsoWeek(
        DateTime(2026, 12, 21),
        DateTime(2026, 12, 27),
      ),
      isTrue,
    );
    expect(
      AppDateUtils.isSameIsoWeek(DateTime(2026, 12, 27), DateTime(2027, 1, 1)),
      isFalse,
    );
  });

  test('leap day is handled correctly', () {
    expect(AppDateUtils.getDateKey(DateTime(2024, 2, 29)), '2024-02-29');
    expect(
      AppDateUtils.getIsoWeekKey(DateTime(2024, 2, 29)),
      AppDateUtils.getIsoWeekKey(DateTime(2024, 2, 26)),
    );
  });
}
