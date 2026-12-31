import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'ordinary popup rows announce availability without a checked state',
    (tester) async {
      final selected = <int>[];
      final app = d.hostApp(
        d.PopupMenuButton<int>(
          onSelected: selected.add,
          itemBuilder: (_) => const [
            d.PopupMenuItem(value: 1, child: d.Text('Check all')),
            d.PopupMenuItem(
              value: 2,
              enabled: false,
              child: d.Text('Clear checked'),
            ),
          ],
          child: const d.Text('Actions'),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NativeUIAppHost(app: app)),
        ),
      );
      await tester.tap(find.text('Actions'));
      await tester.pumpAndSettle();
      for (final label in ['Check all', 'Clear checked']) {
        final enabled = label == 'Check all';
        expect(
          tester.getSemantics(find.text(label)),
          isSemantics(
            label: label,
            hasCheckedState: false,
            hasEnabledState: true,
            isEnabled: enabled,
            hasTapAction: enabled,
          ),
        );
      }
      await tester.tap(find.text('Clear checked'));
      await tester.pumpAndSettle();
      expect(selected, isEmpty);
      tester.semantics.tap(find.semantics.byLabel('Check all'));
      await tester.pumpAndSettle();
      expect(selected, [1]);
      expect(find.text('Clear checked'), findsNothing);
    },
  );
}
