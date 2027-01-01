import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'a checkbox tile announces its label and state together and changes once per tap',
    (tester) async {
      final changes = <bool?>[];
      final app = d.hostApp(
        d.StatefulBuilder(
          builder: (_, setState) => d.CheckboxListTile(
            title: const d.Text('I agree'),
            subtitle: const d.Text('Privacy policy'),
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
      void check(bool checked) {
        expect(
          find.semantics.byLabel('I agree\nPrivacy policy').evaluate().single,
          isSemantics(
            hasCheckedState: true,
            isChecked: checked,
            hasSelectedState: false,
            hasTapAction: true,
          ),
        );
      }

      check(false);
      await tester.tap(find.text('I agree'));
      await tester.pumpAndSettle();
      check(true);
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      check(false);
      expect(changes, [true, false]);
    },
  );

  testWidgets(
    'a disabled checkbox tile announces its state without an action',
    (tester) async {
      final app = d.hostApp(
        const d.CheckboxListTile(
          title: d.Text('Consent'),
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
        find.semantics.byLabel('Consent').evaluate().single,
        isSemantics(
          hasCheckedState: true,
          isChecked: true,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
    },
  );
}
