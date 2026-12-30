import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> mount(
    WidgetTester tester,
    d.MaterialBanner banner, {
    double width = 320,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: width,
            child: NativeUIAppHost(
              app: d.hostApp(
                d.Column(
                  children: [
                    banner,
                    const d.Expanded(child: d.Center(child: d.Text('Page'))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a guest prompt keeps its leading icon and action inline on a phone',
    (tester) async {
      var taps = 0;
      const message =
          'Save your guest account to keep your trips when you change phones.';
      await mount(
        tester,
        d.MaterialBanner(
          leading: const d.Icon(d.Icons.person_outline),
          content: const d.Text(message),
          actions: [
            d.TextButton(
              onPressed: () => taps++,
              child: const d.Text('SAVE ACCOUNT'),
            ),
          ],
        ),
      );
      final content = tester.getRect(find.text(message));
      final action = tester.getRect(find.text('SAVE ACCOUNT'));
      expect(content.left, greaterThan(30));
      expect(content.right, lessThanOrEqualTo(action.left));
      expect(action.center.dy, closeTo(content.center.dy, 1));
      expect(action.right, lessThanOrEqualTo(320));
      await tester.tap(find.text('SAVE ACCOUNT'));
      await tester.pumpAndSettle();
      expect(taps, 1);
    },
  );

  testWidgets('a forced action below the message respects minimum height', (
    tester,
  ) async {
    await mount(
      tester,
      const d.MaterialBanner(
        forceActionsBelow: true,
        minActionBarHeight: 80,
        content: d.Text('Notice'),
        actions: [d.Text('Action')],
      ),
    );
    expect(
      tester.getCenter(find.text('Action')).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.text('Notice')).dy + 40),
    );
  });

  testWidgets('multiple actions wrap below the message on narrow screens', (
    tester,
  ) async {
    await mount(
      tester,
      d.MaterialBanner(
        content: const d.Text('Notice'),
        actions: [
          d.TextButton(onPressed: () {}, child: const d.Text('Maybe later')),
          d.TextButton(onPressed: () {}, child: const d.Text('Save account')),
        ],
      ),
      width: 180,
    );
    expect(
      tester.getTopLeft(find.text('Maybe later')).dy,
      greaterThan(tester.getBottomLeft(find.text('Notice')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Save account')).dy,
      greaterThan(tester.getBottomLeft(find.text('Maybe later')).dy),
    );
  });
}
