/// The selectable ranges for filtering expenses.
enum TimeRange { all, week, month, year }

extension TimeRangeX on TimeRange {
  /// Returns the start date (inclusive) for this range.
  DateTime startDate({DateTime? now}) {
    final n = now ?? DateTime.now();
    switch (this) {
      case TimeRange.week:
        return n.subtract(const Duration(days: 7));
      case TimeRange.month:
        // Dart normalizes months (e.g., month 0 -> December of previous year)
        return DateTime(n.year, n.month - 1, n.day);
      case TimeRange.year:
        return DateTime(n.year - 1, n.month, n.day);
      case TimeRange.all:
        return DateTime(1970);
    }
  }
}
