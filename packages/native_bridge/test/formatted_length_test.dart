import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/testing.dart' show AppTester;
import 'package:dart_not_native/widgets.dart' as dnn;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'length applies after filtering and counts whole grapheme clusters',
    () async {
      final edits = <String>[];
      final ui = AppTester.widget(
        dnn.TextField(
          key: const dnn.ValueKey('field'),
          inputFormatters: [dnn.FilteringTextInputFormatter.deny('!')],
          onChanged: edits.add,
          maxLength: 1,
        ),
      );
      addTearDown(ui.app.unmount);
      await ui.typeInto('field', '!👍🏾abc');
      expect(edits, ['👍🏾']);
      expect(ui.get('field').props['initialValue'], '👍🏾');
      expect(ui.get('field').props['selectionBase'], '👍🏾'.length);
    },
  );

  test('inserting at capacity preserves the suffix and caret', () async {
    final edits = <String>[];
    final controller = dnn.TextEditingController(text: '123')
      ..selection = const dnn.TextSelection.collapsed(offset: 1);
    addTearDown(controller.dispose);
    final ui = AppTester.widget(
      dnn.TextField(
        key: const dnn.ValueKey('field'),
        controller: controller,
        inputFormatters: [dnn.FilteringTextInputFormatter.digitsOnly],
        maxLength: 3,
        onChanged: edits.add,
      ),
    );
    addTearDown(ui.app.unmount);
    await ui.typeInto('field', '1923');
    expect(controller.text, '123');
    expect(controller.selection.baseOffset, 1);
    expect(edits, isEmpty);
    controller.selection = const dnn.TextSelection(
      baseOffset: 1,
      extentOffset: 2,
    );
    await ui.typeInto('field', '19-3');
    expect(controller.text, '193');
    expect(edits, ['193']);
  });

  testWidgets('pasted punctuation does not consume the length limit', (
    tester,
  ) async {
    final edits = <String>[];
    final app = dnn.hostApp(
      dnn.TextFormField(
        inputFormatters: [
          dnn.FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9 ]')),
        ],
        maxLength: 7,
        onChanged: edits.add,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NativeUIAppHost(app: app)),
      ),
    );
    final field = find.byType(TextField);
    await tester.showKeyboard(field);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'a-!Bc 2345',
        selection: TextSelection.collapsed(offset: 4),
      ),
    );
    await tester.pumpAndSettle();
    expect(edits, ['aBc 234']);
    expect(tester.widget<TextField>(field).controller!.selection.baseOffset, 2);
    expect(find.text('7/7'), findsOneWidget);
  });
}
