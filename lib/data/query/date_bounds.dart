/// Exclusive upper bound that still covers the whole second of [inclusiveEnd].
///
/// Range ends are built as `23:59:59`, but stored dates keep milliseconds, so
/// an entry at `23:59:59.500` fell outside `date <= end`. Querying
/// `date < exclusiveEnd(end)` includes it.
DateTime exclusiveEnd(DateTime inclusiveEnd) {
  final e = inclusiveEnd;
  final truncated = e.isUtc
      ? DateTime.utc(e.year, e.month, e.day, e.hour, e.minute, e.second)
      : DateTime(e.year, e.month, e.day, e.hour, e.minute, e.second);
  return truncated.add(const Duration(seconds: 1));
}

/// Whether [date] lies in the inclusive range [start]–[inclusiveEnd],
/// counting every moment of the end's final second.
bool isWithinRange(DateTime date, DateTime start, DateTime inclusiveEnd) =>
    !date.isBefore(start) && date.isBefore(exclusiveEnd(inclusiveEnd));
