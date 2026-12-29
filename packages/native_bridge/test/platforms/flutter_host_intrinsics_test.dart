import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'a scrollable AlertDialog can measure a hosted segmented control',
    (tester) async {
      var selected = 'Lent';
      final app = d.hostApp(
        d.StatefulBuilder(
          builder: (_, setState) => d.SegmentedButton<String>(
            segments: const [
              d.ButtonSegment(value: 'Lent', label: d.Text('Lent')),
              d.ButtonSegment(value: 'Borrowed', label: d.Text('Borrowed')),
            ],
            selected: {selected},
            showSelectedIcon: false,
            onSelectionChanged: (values) =>
                setState(() => selected = values.single),
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: AlertDialog(
            scrollable: true,
            title: const Text('Loan'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NativeUIAppHost(app: app),
                const TextField(),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Borrowed'));
      await tester.pumpAndSettle();
      expect(selected, 'Borrowed');
    },
    variant: TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}
