import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a filled action keeps its Material type, colors and callback', (
    tester,
  ) async {
    var taps = 0;
    final app = d.hostApp(
      d.FilledButton(
        style: d.FilledButton.styleFrom(
          backgroundColor: const d.Color(0xffba1a1a),
          foregroundColor: const d.Color(0xffffffff),
        ),
        onPressed: () => taps++,
        child: const d.Text('Delete'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NativeUIAppHost(app: app)),
      ),
    );
    final button = find.widgetWithText(FilledButton, 'Delete');
    expect(button, findsOneWidget);
    final style = tester.widget<FilledButton>(button).style!;
    expect(style.backgroundColor!.resolve({}), const Color(0xffba1a1a));
    expect(style.foregroundColor!.resolve({}), Colors.white);
    await tester.tap(button);
    expect(taps, 1);
  });

  testWidgets(
    'disabled filled, tonal and explicitly colored elevated actions stay distinct',
    (tester) async {
      final app = d.hostApp(
        d.Column(
          children: [
            const d.FilledButton(onPressed: null, child: d.Text('Save')),
            d.FilledButton.tonal(
              onPressed: () {},
              child: const d.Text('Tonal'),
            ),
            d.ElevatedButton(
              style: d.ElevatedButton.styleFrom(
                backgroundColor: const d.Color(0xffba1a1a),
              ),
              onPressed: () {},
              child: const d.Text('Raised'),
            ),
          ],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NativeUIAppHost(app: app)),
        ),
      );
      expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
      expect(
        tester.getSemantics(find.text('Save')),
        isSemantics(
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      expect(find.widgetWithText(FilledButton, 'Tonal'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Raised'), findsOneWidget);
    },
  );
}
