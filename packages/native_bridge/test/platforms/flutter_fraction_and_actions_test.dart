import 'package:dart_not_native/platforms/flutter_renderer.dart';
import 'package:dart_not_native/widgets.dart' as n;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a bar takes a fraction of its parent after resizing', (
    tester,
  ) async {
    Future<void> size(double width) async {
      await tester.pumpWidget(
        MaterialApp(
          home: NativeUIAppHost(
            key: UniqueKey(),
            app: n.hostApp(
              n.Center(
                child: n.SizedBox(
                  width: width,
                  height: 100,
                  child: const n.FractionallySizedBox(
                    widthFactor: .25,
                    heightFactor: .5,
                    child: n.Text('bar'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.text('bar')), Size(width / 4, 50));
    }

    await size(200);
    await size(320);
  });

  for (final padded in [false, true]) {
    testWidgets(
      'dialog actions remain reachable at large text sizes (padding: $padded)',
      (tester) async {
        tester.view.physicalSize = const Size(340, 844);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        var restored = false;
        await tester.pumpWidget(
          MaterialApp(
            home: NativeUIAppHost(
              app: n.hostApp(
                n.MaterialApp(
                  home: n.Builder(
                    builder: (context) => n.FilledButton(
                      onPressed: () => n.showDialog<void>(
                        context: context,
                        builder: (_) => n.AlertDialog(
                          content: const n.Text('Restore entries?'),
                          actionsPadding: padded
                              ? const n.EdgeInsets.all(4)
                              : null,
                          actions: [
                            n.TextButton(
                              onPressed: () {},
                              child: const n.Text('Cancel'),
                            ),
                            n.TextButton(
                              onPressed: () => restored = true,
                              child: const n.Text('Restore'),
                            ),
                          ],
                        ),
                      ),
                      child: const n.Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(find.text('Restore')).dy,
          greaterThan(tester.getTopLeft(find.text('Cancel')).dy),
        );
        await tester.tap(find.text('Restore'));
        expect(restored, isTrue);
      },
    );
  }
}
