import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('filter chips retain button semantics when toggled', (
    tester,
  ) async {
    var selected = false;
    final app = d.hostApp(
      d.StatefulBuilder(
        builder: (_, setState) => d.Wrap(
          children: [
            d.FilterChip(
              label: const d.Text('Mon'),
              selected: selected,
              onSelected: (value) => setState(() => selected = value),
            ),
            const d.ChoiceChip(
              label: d.Text('Tue'),
              selected: false,
              onSelected: null,
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Center(child: NativeUIAppHost(app: app)),
      ),
    );
    await tester.pumpAndSettle();
    void expectSelected(bool expected) {
      expect(
        find.semantics.byLabel('Mon').evaluate().single,
        isSemantics(isButton: true, isSelected: expected, hasTapAction: true),
      );
    }

    expectSelected(false);
    await tester.tap(find.text('Mon'));
    await tester.pumpAndSettle();
    expectSelected(true);
    await tester.tap(find.text('Mon'));
    await tester.pumpAndSettle();
    expectSelected(false);
    expect(
      find.semantics.byLabel('Tue').evaluate().single,
      isSemantics(
        isButton: true,
        isEnabled: false,
        hasEnabledState: true,
        hasTapAction: false,
      ),
    );
  });
}
