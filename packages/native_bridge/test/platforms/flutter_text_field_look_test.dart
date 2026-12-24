/// A text field's look, drawn by the Flutter renderer.
library;

import 'package:dart_not_native/core.dart';
import 'package:dart_not_native/platforms/flutter_renderer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const green = Color(0xFF2E7D32);
const cream = Color(0xFFFFF8E1);

void main() {
  late FlutterUIRenderer renderer;

  setUp(() => renderer = FlutterUIRenderer());
  tearDown(() => renderer.dispose());

  Future<TextField> show(
    WidgetTester tester,
    Map<String, dynamic> props,
  ) async {
    await renderer.render(
      UIBuilder.scaffold(
        body: WidgetNode(
          type: 'TextField',
          props: {'eventId': 'e', 'hint': 'Hint', ...props},
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(home: Builder(builder: renderer.build)),
    );
    return tester.widget<TextField>(find.byType(TextField));
  }

  testWidgets('keyboard hints update without losing typed text', (tester) async {
    final node = UIBuilder.textField(
      hint: 'Code',
      eventId: 'e',
      autocorrect: false,
      enableSuggestions: false,
    );
    final field = await show(tester, node.props);
    expect(field.autocorrect, isFalse);
    expect(field.enableSuggestions, isFalse);
    await tester.enterText(find.byType(TextField), 'AB12');
    final reset = await show(tester, {});
    expect(reset.autocorrect, isTrue);
    expect(reset.enableSuggestions, isTrue);
    expect(reset.controller!.text, 'AB12');
  });

  testWidgets('versioned updates preserve newer typing and move the caret', (
    tester,
  ) async {
    final field = await show(tester, {
      'initialValue': '123',
      'valueVersion': 0,
      'selectionBase': 1,
      'selectionExtent': 1,
    });
    final controller = field.controller!;
    expect(controller.selection.baseOffset, 1);
    await tester.enterText(find.byType(TextField), '1234');
    await show(tester, {'initialValue': '12', 'valueVersion': 0});
    expect(controller.text, '1234');
    await show(tester, {
      'initialValue': '1234',
      'valueVersion': 1,
      'selectionBase': 2,
      'selectionExtent': 2,
    });
    expect(controller.selection.baseOffset, 2);
  });

  testWidgets('a field that says nothing is the outlined box it was', (
    tester,
  ) async {
    final field = await show(tester, {});

    expect(field.style, isNull);
    expect(field.decoration!.border, isA<OutlineInputBorder>());
    expect(field.decoration!.filled, isFalse);
  });

  testWidgets('what is typed takes its colour, size and weight', (
    tester,
  ) async {
    final field = await show(tester, {
      'textColor': '#2e7d32',
      'fontSize': 20,
      'fontWeight': 600,
    });

    expect(field.style!.color, green);
    expect(field.style!.fontSize, 20);
    expect(field.style!.fontWeight, FontWeight.w600);
  });

  testWidgets('a fill', (tester) async {
    final field = await show(tester, {'fillColor': '#fff8e1'});

    expect(field.decoration!.filled, isTrue);
    expect(field.decoration!.fillColor, cream);
  });

  testWidgets('no outline', (tester) async {
    final field = await show(tester, {'border': 'none'});

    expect(field.decoration!.border, InputBorder.none);
  });

  testWidgets('an underline', (tester) async {
    final field = await show(tester, {'border': 'underline'});

    expect(field.decoration!.border, isA<UnderlineInputBorder>());
  });

  testWidgets('a box in the colour, width and radius it was given, at rest '
      'and with the caret in it', (tester) async {
    final field = await show(tester, {
      'border': 'outline',
      'borderColor': '#2e7d32',
      'borderWidth': 2,
      'borderRadius': 12,
    });

    for (final border in [
      field.decoration!.border,
      field.decoration!.enabledBorder,
      field.decoration!.focusedBorder,
    ]) {
      final box = border! as OutlineInputBorder;
      expect(box.borderSide.color, green);
      expect(box.borderSide.width, 2);
      expect(box.borderRadius, BorderRadius.circular(12));
    }
  });

  testWidgets('the room inside', (tester) async {
    final field = await show(tester, {
      'contentPadding': [20, 8, 4, 6],
    });

    expect(
      field.decoration!.contentPadding,
      const EdgeInsets.fromLTRB(20, 8, 4, 6),
    );
  });

  testWidgets('each state has its own outline, and the words around the '
      'field their styles', (tester) async {
    final field = await show(tester, {
      'border': 'outline',
      'borderColor': '#111111',
      'focusedBorderColor': '#2e7d32',
      'focusedBorderWidth': 2,
      'errorBorderColor': '#b00020',
      'disabledBorderColor': '#cccccc',
      'hintStyle': {'color': '#2e7d32'},
      'labelStyle': {'fontSize': 18},
      'helperStyle': {'fontWeight': 700},
    });
    final decoration = field.decoration!;
    expect(decoration.focusedBorder!.borderSide.color, green);
    expect(decoration.focusedBorder!.borderSide.width, 2);
    expect(
      decoration.errorBorder!.borderSide.color,
      const Color(0xFFB00020),
    );
    expect(
      decoration.focusedErrorBorder!.borderSide.color,
      const Color(0xFFB00020),
    );
    expect(
      decoration.disabledBorder!.borderSide.color,
      const Color(0xFFCCCCCC),
    );
    expect(decoration.hintStyle!.color, green);
    expect(decoration.labelStyle!.fontSize, 18);
    expect(decoration.helperStyle!.fontWeight, FontWeight.w700);
  });
}
