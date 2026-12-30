import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('action chips are buttons without a selected state', (
    tester,
  ) async {
    var taps = 0;
    final app = d.hostApp(
      d.Wrap(
        children: [
          d.ActionChip(label: const d.Text('Milk'), onPressed: () => taps++),
          const d.ActionChip(label: d.Text('Tea')),
          const d.Chip(label: d.Text('Tag')),
        ],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Center(child: NativeUIAppHost(app: app)),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.semantics.byLabel('Milk').evaluate().single,
      isSemantics(isButton: true, hasSelectedState: false, hasTapAction: true),
    );
    expect(
      find.semantics.byLabel('Tea').evaluate().single,
      isSemantics(
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
        hasSelectedState: false,
        hasTapAction: false,
      ),
    );
    expect(
      find.semantics.byLabel('Tag').evaluate().single,
      isSemantics(isButton: false, hasTapAction: false),
    );
    await tester.tap(find.text('Milk'));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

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
