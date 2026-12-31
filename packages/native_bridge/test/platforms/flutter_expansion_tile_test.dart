import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the header announces its state on every toggle', (tester) async {
    final changes = <bool>[];
    final app = d.hostApp(
      d.ExpansionTile(
        title: const d.Text('Profiles'),
        subtitle: const d.Text('Private'),
        onExpansionChanged: changes.add,
        children: const [d.Text('Details')],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NativeUIAppHost(app: app)),
      ),
    );
    await tester.pumpAndSettle();
    final title = find.text('Profiles');
    final strings = MaterialLocalizations.of(tester.element(title));
    void check(bool open) {
      expect(
        tester.getSemantics(title),
        isSemantics(
          label: 'Profiles\nPrivate',
          hint: open ? strings.collapsedHint : strings.expandedHint,
          hasExpandedState: true,
          isExpanded: open,
          hasTapAction: true,
          isEnabled: true,
        ),
      );
      expect(find.text('Details'), open ? findsOneWidget : findsNothing);
    }

    check(false);
    await tester.tap(title);
    await tester.pumpAndSettle();
    check(true);
    await tester.tap(title);
    await tester.pumpAndSettle();
    check(false);
    expect(changes, [true, false]);
  });

  testWidgets('initially open, disabled headers announce state without a tap', (
    tester,
  ) async {
    final app = d.hostApp(
      const d.ExpansionTile(
        title: d.Text('Details'),
        initiallyExpanded: true,
        enabled: false,
        children: [d.Text('Visible')],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NativeUIAppHost(app: app)),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.text('Details')),
      isSemantics(
        hint: 'Expanded',
        hasExpandedState: true,
        isExpanded: true,
        hasTapAction: false,
        isEnabled: false,
      ),
    );
    expect(find.text('Visible'), findsOneWidget);
  });
}
