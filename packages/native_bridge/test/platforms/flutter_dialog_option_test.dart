import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'dialog options match Material insets and respect explicit padding',
    (tester) async {
      var taps = 0;
      Widget option(String label, {d.EdgeInsets? padding}) => NativeUIAppHost(
        app: d.hostApp(
          d.SimpleDialogOption(
            padding: padding,
            onPressed: () => taps++,
            child: d.Text(label),
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SimpleDialog(
            title: const Text('Choose'),
            children: [
              SimpleDialogOption(
                onPressed: () {},
                child: const Text('Material'),
              ),
              option('Default'),
              option(
                'Custom',
                padding: const d.EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 3,
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final reference = find.text('Material');
      final standard = find.text('Default');
      final custom = find.text('Custom');
      expect(tester.getTopLeft(standard).dx, tester.getTopLeft(reference).dx);
      expect(
        tester.getSemantics(standard).rect.height,
        tester.getSemantics(reference).rect.height,
      );
      expect(
        tester.getTopLeft(custom).dx,
        tester.getTopLeft(reference).dx - 18,
      );
      expect(
        tester.getSemantics(custom).rect.height,
        tester.getSize(custom).height + 6,
      );
      await tester.tap(standard);
      expect(taps, 1);
    },
  );
}
