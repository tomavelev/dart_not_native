import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final value in <double?>[null, 0.42]) {
    final mode = value == null ? 'indeterminate' : 'determinate';
    testWidgets('$mode ring keeps its stroke inside a button-sized box', (
      tester,
    ) async {
      final ring = d.SizedBox.square(
        dimension: 20,
        child: d.CircularProgressIndicator(
          value: value,
          strokeWidth: 3.5,
          semanticsLabel: 'Joining',
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(child: NativeUIAppHost(app: d.hostApp(ring))),
          ),
        ),
      );
      await tester.pump();
      final finder = find.byType(CircularProgressIndicator);
      final indicator = tester.widget<CircularProgressIndicator>(finder);
      expect(indicator.strokeWidth, 3.5);
      expect(indicator.value, value);
      expect(tester.getSize(finder), const Size.square(20));
      expect(tester.getSemantics(finder).label, 'Joining');
    });
  }

  for (final circular in [false, true]) {
    for (final value in <double?>[null, 0.42]) {
      final shape = circular ? 'circular' : 'linear';
      final mode = value == null ? 'indeterminate' : 'determinate';
      testWidgets('$mode $shape progress exposes its label and value', (
        tester,
      ) async {
        const label = 'Photo upload';
        final indicator = circular
            ? d.CircularProgressIndicator(value: value, semanticsLabel: label)
            : d.LinearProgressIndicator(value: value, semanticsLabel: label);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: NativeUIAppHost(app: d.hostApp(indicator))),
          ),
        );
        await tester.pump();
        if (circular) {
          final ring = tester.widget<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator),
          );
          expect(ring.strokeWidth, 4.0);
        }
        final node = tester.getSemantics(
          find.byType(
            circular ? CircularProgressIndicator : LinearProgressIndicator,
          ),
        );
        expect(node.label, label);
        expect(node.value, value == null ? isEmpty : contains('42'));
      });
    }
  }
}
