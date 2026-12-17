import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/domain/services/fixed_clock.dart';
import 'package:subtrack/domain/value_objects/local_date.dart';

void main() {
  test('fromDateTime uses the wall-clock date of the DateTime', () {
    // Local times right before and after midnight are different days.
    expect(
      LocalDate.fromDateTime(DateTime(2026, 12, 31, 23, 59, 59)),
      LocalDate(2026, 12, 31),
    );
    expect(
      LocalDate.fromDateTime(DateTime(2027, 1, 1, 0, 0, 1)),
      LocalDate(2027, 1, 1),
    );
    // A UTC instant keeps its UTC date; callers convert with toLocal().
    expect(
      LocalDate.fromDateTime(DateTime.utc(2026, 12, 31, 23, 30)),
      LocalDate(2026, 12, 31),
    );
  });

  test('FixedClock today follows the local date of now', () {
    expect(
      FixedClock(DateTime(2027, 1, 1, 0, 30)).today(),
      LocalDate(2027, 1, 1),
    );
  });

  test('daysUntil is calendar days, independent of DST and time', () {
    // Spans the US and EU DST changes; still plain calendar days.
    expect(LocalDate(2027, 3, 1).daysUntil(LocalDate(2027, 4, 1)), 31);
    expect(LocalDate(2027, 10, 1).daysUntil(LocalDate(2027, 11, 15)), 45);
    expect(LocalDate(2028, 2, 28).daysUntil(LocalDate(2028, 3, 1)), 2);
    expect(LocalDate(2027, 1, 1).daysUntil(LocalDate(2026, 12, 31)), -1);
  });

  test('parse, toString and normalisation', () {
    expect(LocalDate.parse('2028-02-29'), LocalDate(2028, 2, 29));
    expect(LocalDate(2027, 13, 1), LocalDate(2028, 1, 1));
    expect(LocalDate(2027, 2, 29), LocalDate(2027, 3, 1));
    expect(LocalDate(2027, 1, 5).toString(), '2027-01-05');
    expect(() => LocalDate.parse('2027-1-5'), throwsFormatException);
  });
}
