import 'package:expense_app/data/export/csv_export_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CSV rows show category names and keep unknown ids', () {
    final rows = CsvExportService.withCategoryNames(
      [
        {'id': 1, 'category': 'food', 'amount': 100},
        {'id': 2, 'category': 'custom-9', 'amount': 5},
        {'id': 3, 'category': 'gone', 'amount': 7},
      ],
      {'food': 'Food & Dining', 'custom-9': 'Pet care'},
    );
    expect(rows.map((r) => r['category']), [
      'Food & Dining',
      'Pet care',
      'gone',
    ]);
    expect(rows.first['amount'], 100);
  });
}
