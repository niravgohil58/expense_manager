/// What the user chose in a list filter sheet.
class FilterSheetResult<F> {
  /// Apply [filters] to the list.
  const FilterSheetResult.apply(F this.filters) : clearAll = false;

  /// Reset every filter and the search box.
  const FilterSheetResult.clearAll() : filters = null, clearAll = true;

  final F? filters;
  final bool clearAll;
}

/// Whether [start]–[end] is exactly the current calendar month.
bool isThisMonthRange(DateTime? start, DateTime? end) {
  if (start == null || end == null) return false;
  final now = DateTime.now();
  final s = DateTime(now.year, now.month, 1);
  final e = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
  return start.year == s.year &&
      start.month == s.month &&
      start.day == s.day &&
      end.year == e.year &&
      end.month == e.month &&
      end.day == e.day;
}

/// Whether [start]–[end] spans roughly the last 30 days.
bool isLast30DaysRange(DateTime? start, DateTime? end) {
  if (start == null || end == null) return false;
  final diff = end.difference(start).inDays;
  return diff >= 28 && diff <= 32;
}
