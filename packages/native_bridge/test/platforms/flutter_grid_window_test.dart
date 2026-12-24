import 'package:dart_not_native/platforms/flutter_renderer.dart';
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final horizontal in [false, true]) {
    testWidgets(
      'measured ${horizontal ? "horizontal" : "vertical"} grid positions cells',
      (tester) async {
        final grid = d.GridView.builder(
          scrollDirection: horizontal ? d.Axis.horizontal : d.Axis.vertical,
          padding: const d.EdgeInsets.all(10),
          gridDelegate: const d.SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 4,
            childAspectRatio: 2,
          ),
          itemCount: 1001,
          itemBuilder: (_, i) => d.Text('cell $i'),
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Material(
              child: Center(
                child: SizedBox(
                  width: 324,
                  height: 224,
                  child: NativeUIAppHost(app: d.hostApp(grid)),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        Offset at(int i) => tester.getTopLeft(find.text('cell $i'));
        final first = at(0);
        expect(
          at(1) - first,
          horizontal ? const Offset(0, 104) : const Offset(154, 0),
        );
        expect(
          at(2) - first,
          horizontal ? const Offset(58, 0) : const Offset(0, 83),
        );
        expect(find.text('cell 1000'), findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
