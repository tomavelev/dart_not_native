import 'package:dart_not_native/material.dart';
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/ordered_form.dart';

void main() {
  testWidgets(
    'Tab and return keys use the same live order',
    (tester) async {
      final submits = <String>[];
      final app = d.hostApp(OrderedForm(onSubmit: submits.add));
      await tester.pumpWidget(MaterialApp(home: NativeUIAppHost(app: app)));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      FocusNode node(int index) =>
          tester.widget<TextField>(fields.at(index)).focusNode!;
      Future<void> tab({bool reverse = false}) async {
        if (reverse) {
          await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        if (reverse) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pumpAndSettle();
      }

      await tab();
      expect(node(1).hasFocus, isTrue, reason: 'enter at logical first');
      await tab();
      expect(node(4).hasFocus, isTrue);
      await tab(reverse: true);
      expect(node(1).hasFocus, isTrue);
      expect(submits, isEmpty);
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      expect(node(4).hasFocus, isTrue);
      await tab();
      expect(node(0).hasFocus, isTrue);
      await tab();
      expect(
        Focus.of(tester.element(find.text('Change order'))).hasFocus,
        isTrue,
      );
      await tab(reverse: true);
      expect(node(0).hasFocus, isTrue);
      await tester.testTextInput.receiveAction(
        Theme.of(tester.element(fields.first)).platform == TargetPlatform.iOS
            ? TextInputAction.done
            : TextInputAction.previous,
      );
      await tester.pumpAndSettle();
      expect(node(4).hasFocus, isTrue);
      expect(submits, ['First', 'Last']);
      final original = node(1);
      await tester.tap(find.text('Change order'));
      await tester.pumpAndSettle();
      expect(node(1), same(original));
      await tester.showKeyboard(fields.at(1));
      await tab();
      expect(node(0).hasFocus, isTrue);
    },
    variant: TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets('Tab stays inside a dialog with fields and an action', (
    tester,
  ) async {
    late d.BuildContext page;
    final app = d.hostApp(
      d.MaterialApp(
        home: d.Builder(
          builder: (context) {
            page = context;
            return const d.TextField(key: d.ValueKey('last'));
          },
        ),
      ),
    );
    await tester.pumpWidget(MaterialApp(home: NativeUIAppHost(app: app)));
    await tester.pumpAndSettle();
    await tester.showKeyboard(find.byType(TextField));
    final answer = showOrderedDialog(page);
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    FocusNode node(int index) =>
        tester.widget<TextField>(fields.at(index)).focusNode!;
    final action = Focus.of(tester.element(find.text('Close')));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(node(2).hasFocus, isTrue);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(node(1).hasFocus, isTrue);
    for (final stop in [action, node(2), node(1)]) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(node(0).hasFocus, isFalse);
      expect(stop.hasFocus, isTrue);
    }
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await answer;
  });
}
