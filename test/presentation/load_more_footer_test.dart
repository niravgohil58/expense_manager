import 'package:expense_app/presentation/widgets/load_more_footer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('fires once when it first appears, then again for a new key', (
    tester,
  ) async {
    var calls = 0;
    Widget host(int key) => MaterialApp(
      home: Scaffold(
        body: LoadMoreFooter(key: ValueKey<int>(key), onVisible: () => calls++),
      ),
    );

    await tester.pumpWidget(host(1));
    await tester.pump();
    expect(calls, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Rebuilding with the same key does not fire again.
    await tester.pumpWidget(host(1));
    await tester.pump();
    expect(calls, 1);

    // A new page gives a new key, so the next page is requested.
    await tester.pumpWidget(host(2));
    await tester.pump();
    expect(calls, 2);
  });

  testWidgets('a long lazy list only builds the footer near the end', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView.builder(
            itemCount: 101,
            itemBuilder: (context, i) => i == 100
                ? LoadMoreFooter(onVisible: () => calls++)
                : SizedBox(height: 60, child: Text('row $i')),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(calls, 0);

    await tester.drag(find.byType(ListView), const Offset(0, -10000));
    await tester.pump();
    await tester.pump();
    expect(calls, 1);
  });
}
