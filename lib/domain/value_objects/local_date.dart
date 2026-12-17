/// A calendar date without time or time zone (docs/architecture.md §3.2, §12).
///
/// Due dates are always stored as [LocalDate]; never store them as
/// `DateTime`. Serialises to and from ISO 8601 `yyyy-MM-dd`.
class LocalDate implements Comparable<LocalDate> {
  /// Creates a date; out-of-range values are normalised like `DateTime`
  /// (e.g. month 13 becomes January of the next year).
  factory LocalDate(int year, int month, int day) =>
      LocalDate._fromUtc(DateTime.utc(year, month, day));

  const LocalDate._(this.year, this.month, this.day);

  LocalDate._fromUtc(DateTime utc) : this._(utc.year, utc.month, utc.day);

  /// The calendar date of [dateTime] in its own time zone.
  factory LocalDate.fromDateTime(DateTime dateTime) =>
      LocalDate(dateTime.year, dateTime.month, dateTime.day);

  /// Parses `yyyy-MM-dd`.
  factory LocalDate.parse(String iso) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(iso);
    if (match == null) {
      throw FormatException('Expected yyyy-MM-dd', iso);
    }
    return LocalDate(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  /// JSON hook used by json_serializable.
  factory LocalDate.fromJson(String json) => LocalDate.parse(json);

  final int year;
  final int month;
  final int day;

  DateTime get _utc => DateTime.utc(year, month, day);

  /// Adds calendar days (negative values go back).
  LocalDate addDays(int days) =>
      LocalDate._fromUtc(_utc.add(Duration(days: days)));

  /// Calendar-day difference `other - this`; not based on 24h periods.
  int daysUntil(LocalDate other) => other._utc.difference(_utc).inDays;

  bool isBefore(LocalDate other) => compareTo(other) < 0;
  bool isAfter(LocalDate other) => compareTo(other) > 0;

  /// Midnight of this date in the device's local time zone.
  DateTime toLocalDateTime() => DateTime(year, month, day);

  @override
  int compareTo(LocalDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  String toJson() => toString();

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}
