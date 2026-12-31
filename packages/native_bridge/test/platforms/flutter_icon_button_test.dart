import 'dart:ui' show SemanticsAction;

import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> showButton(WidgetTester tester, d.Widget button) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(child: NativeUIAppHost(app: d.hostApp(button))),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a filled icon button announces its current action and fires once',
    (tester) async {
      var taps = 0;
      await showButton(
        tester,
        d.StatefulBuilder(
          builder: (_, setState) {
            final on = taps.isOdd;
            return d.IconButton.filled(
              icon: d.Icon(on ? d.Icons.flash_off : d.Icons.flash_on),
              tooltip: on ? 'Turn flashlight off' : 'Turn flashlight on',
              onPressed: () => setState(() => taps++),
            );
          },
        ),
      );
      void check(IconData icon, String tooltip) {
        expect(
          tester.getSemantics(find.byIcon(icon)),
          isSemantics(
            tooltip: tooltip,
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            isFocusable: true,
            hasTapAction: true,
          ),
        );
      }

      check(Icons.flash_on, 'Turn flashlight on');
      await tester.tap(find.byIcon(Icons.flash_on));
      await tester.pumpAndSettle();
      expect(taps, 1);
      check(Icons.flash_off, 'Turn flashlight off');

      final node = tester.getSemantics(find.byIcon(Icons.flash_off));
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await tester.pumpAndSettle();
      expect(taps, 2);
      check(Icons.flash_on, 'Turn flashlight on');
    },
  );

  testWidgets(
    'a disabled filled icon button keeps its role without an action',
    (tester) async {
      await showButton(
        tester,
        const d.IconButton.filled(
          icon: d.Icon(d.Icons.flash_on),
          tooltip: 'Flashlight',
          onPressed: null,
        ),
      );
      expect(
        tester.getSemantics(find.byIcon(Icons.flash_on)),
        isSemantics(
          tooltip: 'Flashlight',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
    },
  );

  for (final (variant, makeButton) in [
    ('tonal', d.IconButton.filledTonal),
    ('outlined', d.IconButton.outlined),
  ]) {
    testWidgets('a $variant icon button exposes its enabled action', (
      tester,
    ) async {
      await showButton(
        tester,
        makeButton(icon: const d.Icon(d.Icons.add), onPressed: () {}),
      );
      expect(
        tester.getSemantics(find.byIcon(Icons.add)),
        isSemantics(
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
    });
  }

  testWidgets('a styled toggle reports its selection after a tap', (tester) async {
    var selected = false;
    await showButton(
      tester,
      d.StatefulBuilder(
        builder: (_, setState) => d.IconButton.filled(
          icon: const d.Icon(d.Icons.add),
          selectedIcon: const d.Icon(d.Icons.delete),
          isSelected: selected,
          onPressed: () => setState(() => selected = !selected),
        ),
      ),
    );
    final add = find.byIcon(Icons.add);
    expect(tester.getSemantics(add), isSemantics(isSelected: false));
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byIcon(Icons.delete)),
      isSemantics(isButton: true, isSelected: true, hasTapAction: true),
    );
  });
}
