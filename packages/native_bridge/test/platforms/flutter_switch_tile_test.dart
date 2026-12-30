import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'a switch tile announces its label and state together and changes once per tap',
    (tester) async {
      final changes = <bool>[];
      final app = d.hostApp(
        d.StatefulBuilder(
          builder: (_, setState) => d.SwitchListTile(
            title: const d.Text('Quiet hours'),
            subtitle: const d.Text('Europe/Sofia'),
            value: changes.lastOrNull ?? false,
            onChanged: (value) => setState(() => changes.add(value)),
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Center(child: NativeUIAppHost(app: app)),
        ),
      );
      await tester.pumpAndSettle();
      void check(bool on) {
        expect(
          find.semantics.byLabel('Quiet hours\nEurope/Sofia').evaluate().single,
          isSemantics(hasToggledState: true, isToggled: on, hasTapAction: true),
        );
      }

      check(false);
      await tester.tap(find.text('Quiet hours'));
      await tester.pumpAndSettle();
      check(true);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      check(false);
      expect(changes, [true, false]);
    },
  );

  testWidgets('a disabled switch tile announces its state without an action', (
    tester,
  ) async {
    final app = d.hostApp(
      const d.SwitchListTile(
        title: d.Text('Notifications'),
        value: true,
        onChanged: null,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Center(child: NativeUIAppHost(app: app)),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.semantics.byLabel('Notifications').evaluate().single,
      isSemantics(
        hasToggledState: true,
        isToggled: true,
        hasEnabledState: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
  });
}
