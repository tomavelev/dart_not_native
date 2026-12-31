import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
