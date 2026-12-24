import 'package:dart_not_native/testing.dart';
import 'package:dart_not_native/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('selection changes notify once and preserve reversed ranges', () {
    final c = TextEditingController(text: 'a😀b');
    var calls = 0;
    c.addListener(() => calls++);
    c.selection = const TextSelection(baseOffset: 3, extentOffset: 1);
    c.selection = c.selection;
    expect(c.selection.textInside(c.text), '😀');
    expect(calls, 1);
    expect(
      () => c.selection = const TextSelection.collapsed(offset: 5),
      throwsRangeError,
    );
    final app = AppTester.widget(TextField(controller: c));
    final props = app.ofType('TextField').single.props;
    expect(props['selectionBase'], 3);
    expect(props['selectionExtent'], 1);
    c.clear();
    expect(c.selection, const TextSelection.collapsed(offset: 0));
  });

  test(
    'filter paste and preserve caret, reject without a duplicate callback',
    () async {
      final c = TextEditingController(text: '12');
      final seen = <String>[];
      final app = AppTester.widget(
        TextField(
          key: const ValueKey('edit'),
          controller: c,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: seen.add,
        ),
      );
      final id = app.eventIdOf('edit');
      await app.renderer.handleEvent('${id}_change', {
        'value': '1a32',
        'selectionBase': 3,
        'selectionExtent': 3,
      });
      expect(c.text, '132');
      expect(c.selection.baseOffset, 2);
      expect(app.get('edit').props['valueVersion'], 1);
      await app.enterText(id, '132x');
      await app.enterText(id, '132y');
      expect(app.get('edit').props['valueVersion'], 3);
      expect(seen, ['132']);
    },
  );

  test(
    'a formatter-only field retains the old value across rebuilds',
    () async {
      final app = AppTester.widget(
        TextField(
          key: const ValueKey('edit'),
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            TextInputFormatter.withFunction(
              (old, next) => next.text.length > 2 ? old : next,
            ),
          ],
        ),
      );
      final id = app.eventIdOf('edit');
      await app.enterText(id, 'a12');
      await app.enterText(id, '123');
      expect(app.get('edit').props['initialValue'], '12');
      expect(app.get('edit').props['valueVersion'], 2);
    },
  );

  test(
    'TextFormField waits for composition to commit before filtering',
    () async {
      final c = TextEditingController();
      final app = AppTester.widget(
        TextFormField(
          controller: c,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
      );
      final id = app.ofType('TextField').single.props['eventId'] as String;
      await app.renderer.handleEvent('${id}_change', {
        'value': '1a',
        'composingStart': 1,
        'composingEnd': 2,
      });
      expect(c.text, '1a');
      expect(c.value.composing.textInside(c.text), 'a');
      await app.enterText(id, '1a');
      expect(c.text, '1');
      expect(c.value.composing, TextRange.empty);
    },
  );
}
