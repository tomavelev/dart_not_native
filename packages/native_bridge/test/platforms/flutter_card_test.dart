import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a grid card passes the full inner cell to its tap target', (
    tester,
  ) async {
    var taps = 0;
    final app = d.hostApp(
      d.GridView.extent(
        maxCrossAxisExtent: 180,
        padding: const d.EdgeInsets.all(12),
        crossAxisSpacing: 12,
        children: [
          d.Card(
            clipBehavior: d.Clip.antiAlias,
            child: d.InkWell(
              onTap: () => taps++,
              child: d.Column(
                mainAxisAlignment: d.MainAxisAlignment.center,
                children: [d.Text('Home')],
              ),
            ),
          ),
        ],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            height: 320,
            child: NativeUIAppHost(app: app),
          ),
        ),
      ),
    );
    // Two 142px cells, each with a single 4px margin.
    expect(
      tester.getRect(find.byType(InkWell)),
      const Rect.fromLTWH(16, 16, 134, 134),
    );
    expect(tester.getCenter(find.text('Home')), const Offset(83, 83));
    expect(tester.widget<Card>(find.byType(Card)).clipBehavior, Clip.antiAlias);
    await tester.tapAt(const Offset(83, 142));
    expect(taps, 1);
  });
}
