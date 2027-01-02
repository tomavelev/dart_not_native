import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> show(
    WidgetTester tester,
    d.Widget child, {
    ThemeData? theme,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(body: NativeUIAppHost(app: d.hostApp(child))),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a form keeps its affixes and compact layout through validation',
    (tester) async {
      final key = d.GlobalKey<d.FormState>();
      await show(
        tester,
        d.Form(
          key: key,
          child: d.TextFormField(
            initialValue: '2',
            maxLength: 8,
            decoration: const d.InputDecoration(
              prefixText: 'Qty ',
              suffixText: ' kg',
              counterText: '',
              isDense: true,
              alignLabelWithHint: true,
              helperText: 'First\nSecond',
              helperMaxLines: 2,
              errorStyle: d.TextStyle(fontSize: 17, color: d.Color(0xffAA0011)),
            ),
            validator: (_) => 'Check quantity',
          ),
        ),
      );
      void checkDecoration() {
        final field = tester.widget<TextField>(find.byType(TextField));
        expect(field.decoration!.isDense, isTrue);
        expect(field.decoration!.alignLabelWithHint, isTrue);
        expect(field.decoration!.helperMaxLines, 2);
        expect(find.text('Qty '), findsOneWidget);
        expect(find.text(' kg'), findsOneWidget);
        expect(find.text('1/8'), findsNothing);
        expect(field.controller!.text, '2');
      }

      checkDecoration();
      expect(key.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();
      checkDecoration();
      expect(find.text('Check quantity'), findsOneWidget);
      final style = tester
          .widget<TextField>(find.byType(TextField))
          .decoration!
          .errorStyle!;
      expect(style.fontSize, 17);
      expect(style.color, const Color(0xffAA0011));
    },
  );

  testWidgets('custom counters and permanently floating labels reach Flutter', (
    tester,
  ) async {
    await show(
      tester,
      const d.TextField(
        decoration: d.InputDecoration(
          labelText: 'Item',
          floatingLabelBehavior: d.FloatingLabelBehavior.always,
          counterText: 'Optional',
        ),
      ),
    );
    expect(find.text('Optional'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byType(TextField))
          .decoration!
          .floatingLabelBehavior,
      FloatingLabelBehavior.always,
    );
  });

  testWidgets('the Flutter fill theme applies unless explicitly disabled', (
    tester,
  ) async {
    await show(
      tester,
      const d.Column(
        children: [
          d.TextField(),
          d.TextField(decoration: d.InputDecoration(filled: true)),
          d.TextField(
            decoration: d.InputDecoration(fillColor: d.Color(0xff112233)),
          ),
          d.TextFormField(decoration: d.InputDecoration(filled: false)),
        ],
      ),
      theme: ThemeData(
        inputDecorationTheme: const InputDecorationThemeData(
          filled: true,
          fillColor: Colors.amber,
        ),
      ),
    );
    final fields = tester.widgetList<InputDecorator>(
      find.byType(InputDecorator),
    );
    expect(fields.first.decoration.filled, isTrue);
    expect(fields.first.decoration.fillColor, Colors.amber);
    expect(fields.elementAt(1).decoration.fillColor, Colors.amber);
    expect(fields.elementAt(2).decoration.fillColor, const Color(0xff112233));
    expect(fields.last.decoration.filled, isFalse);
  });

  testWidgets(
    'text and form fields pass selection and cursor options without warnings',
    (tester) async {
      final warnings = <String>[];
      d.WidgetDiagnostics.onUnsupportedProperty = warnings.add;
      addTearDown(() => d.WidgetDiagnostics.onUnsupportedProperty = null);
      await show(
        tester,
        const d.Column(
          children: [
            d.TextField(
              enableInteractiveSelection: false,
              showCursor: false,
              cursorWidth: 3,
              cursorHeight: 16,
              cursorRadius: d.Radius.elliptical(1, 2),
            ),
            d.TextFormField(
              enableInteractiveSelection: false,
              showCursor: false,
              cursorWidth: 3,
              cursorHeight: 16,
              cursorRadius: d.Radius.elliptical(1, 2),
            ),
          ],
        ),
      );
      expect(warnings, isEmpty);
      final editors = tester.widgetList<EditableText>(
        find.byType(EditableText),
      );
      expect(editors, hasLength(2));
      for (final editor in editors) {
        expect(editor.enableInteractiveSelection, isFalse);
        expect(editor.showCursor, isFalse);
        expect(editor.cursorWidth, 3);
        expect(editor.cursorHeight, 16);
        expect(editor.cursorRadius, const Radius.elliptical(1, 2));
      }
    },
  );

  testWidgets('uncapped descriptions grow past four lines', (tester) async {
    await show(
      tester,
      const d.Column(
        mainAxisSize: d.MainAxisSize.min,
        children: [d.TextFormField(maxLines: null, minLines: 2)],
      ),
    );
    final field = find.byType(TextField);
    expect(tester.widget<TextField>(field).maxLines, isNull);
    await tester.enterText(field, '1\n2\n3\n4');
    await tester.pumpAndSettle();
    final height = tester.getSize(field).height;
    await tester.enterText(field, '1\n2\n3\n4\n5');
    await tester.pumpAndSettle();
    expect(tester.getSize(field).height, greaterThan(height));
  });

  testWidgets('specific keyboards survive the form field conversion', (
    tester,
  ) async {
    final types = <d.TextInputType, TextInputType>{
      d.TextInputType.datetime: TextInputType.datetime,
      d.TextInputType.name: TextInputType.name,
      d.TextInputType.streetAddress: TextInputType.streetAddress,
      d.TextInputType.visiblePassword: TextInputType.visiblePassword,
      d.TextInputType.none: TextInputType.none,
      d.TextInputType.text: TextInputType.text,
      d.TextInputType.number: TextInputType.number,
      const d.TextInputType.numberWithOptions(signed: true):
          const TextInputType.numberWithOptions(signed: true),
      const d.TextInputType.numberWithOptions(decimal: true, signed: true):
          const TextInputType.numberWithOptions(decimal: true, signed: true),
    };
    expect(types, hasLength(9));
    for (final entry in types.entries) {
      await show(
        tester,
        d.TextFormField(
          keyboardType: entry.key,
          maxLines: entry.key == d.TextInputType.text ? 2 : 1,
        ),
      );
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).keyboardType,
        entry.value,
        reason: entry.value.toString(),
      );
    }
  });
}
