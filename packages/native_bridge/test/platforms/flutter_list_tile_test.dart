import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> showTile(WidgetTester tester, d.Widget tile) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(child: NativeUIAppHost(app: d.hostApp(tile))),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a tile announces its title, subtitle and button state together',
    (tester) async {
      var taps = 0;
      await showTile(
        tester,
        d.ListTile(
          title: const d.Text('Profile'),
          subtitle: const d.Text('Your name'),
          onTap: () => taps++,
        ),
      );
      final node = find.semantics
          .byLabel('Profile\nYour name')
          .evaluate()
          .single;
      expect(
        node,
        isSemantics(
          isButton: true,
          isFocusable: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(find.text('Your name'));
      expect(taps, 1);
    },
  );

  testWidgets('a disabled action retains its role without an action', (
    tester,
  ) async {
    await showTile(
      tester,
      d.ListTile(
        title: const d.Text('Edit'),
        enabled: false,
        onTap: () => fail('disabled tile fired'),
      ),
    );
    expect(
      tester.getSemantics(find.text('Edit')),
      isSemantics(
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
  });

  testWidgets('a long press alone makes a tile actionable', (tester) async {
    await showTile(
      tester,
      d.ListTile(title: const d.Text('Hold'), onLongPress: () {}),
    );
    expect(
      tester.getSemantics(find.text('Hold')),
      isSemantics(
        isButton: true,
        isEnabled: true,
        hasTapAction: false,
        hasLongPressAction: true,
      ),
    );
  });

  testWidgets('a passive tile has no button role', (tester) async {
    await showTile(tester, const d.ListTile(title: d.Text('Info')));
    expect(
      tester.getSemantics(find.text('Info')),
      isSemantics(isButton: false, hasTapAction: false),
    );
  });
}
