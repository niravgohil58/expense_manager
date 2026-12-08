import 'package:flutter_test/flutter_test.dart';

import 'package:expense_app/core/money/money.dart';
import 'package:expense_app/data/query/date_bounds.dart';

void main() {
  test('range end covers the whole final second', () {
    final start = DateTime(2026, 12, 1);
    final end = DateTime(2026, 12, 31, 23, 59, 59);
    expect(isWithinRange(DateTime(2026, 12, 31, 23, 59, 59, 500), start, end),
        isTrue);
    expect(isWithinRange(DateTime(2027, 1, 1), start, end), isFalse);
    expect(isWithinRange(start, start, end), isTrue);
  });

  test('exclusive end sorts after stored ISO strings in the last second', () {
    final end = DateTime(2026, 12, 31, 23, 59, 59);
    final stored = DateTime(2026, 12, 31, 23, 59, 59, 999).toIso8601String();
    expect(stored.compareTo(exclusiveEnd(end).toIso8601String()), lessThan(0));
  });

  test('roundMoney removes floating-point drift', () {
    expect(roundMoney(0.1 + 0.2), 0.3);
    expect(roundMoney(10.005), closeTo(10.01, 1e-9));
  });
}
