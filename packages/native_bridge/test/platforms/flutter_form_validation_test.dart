import 'dart:ui' show SemanticsValidationResult;

import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a form reports each field result on its own accessible target', (
    tester,
  ) async {
    final key = d.GlobalKey<d.FormState>();
    final app = d.hostApp(
      d.Form(
        key: key,
        child: d.Column(
          children: [
            d.TextFormField(
              decoration: const d.InputDecoration(labelText: 'Nickname'),
              validator: (text) => (text ?? '').isEmpty ? 'Enter a name' : null,
            ),
            d.DropdownButtonFormField<int>(
              decoration: const d.InputDecoration(labelText: 'Birth year'),
              items: const [
                d.DropdownMenuItem(value: 2019, child: d.Text('2019')),
              ],
              onChanged: (_) {},
              validator: (year) => year == null ? 'Choose a birth year' : null,
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NativeUIAppHost(app: app)),
      ),
    );
    await tester.pumpAndSettle();
    final name = find.byType(EditableText);
    final year = find.text('Birth year');
    void check(SemanticsValidationResult result) {
      expect(
        tester.getSemantics(name),
        isSemantics(
          label: 'Nickname',
          isTextField: true,
          validationResult: result,
        ),
      );
      expect(
        tester.getSemantics(year),
        isSemantics(
          label: 'Birth year',
          isButton: true,
          hasTapAction: true,
          validationResult: result,
        ),
      );
    }

    check(SemanticsValidationResult.valid);
    expect(key.currentState!.validate(), isFalse);
    await tester.pumpAndSettle();
    check(SemanticsValidationResult.invalid);
    expect(tester.getSemantics(name).hint, 'Enter a name');
    expect(tester.getSemantics(year).hint, 'Choose a birth year');
    key.currentState!.reset();
    await tester.pumpAndSettle();
    check(SemanticsValidationResult.valid);
  });

  testWidgets(
    'forced errors are invalid and ordinary text fields have no result',
    (tester) async {
      final app = d.hostApp(
        const d.Column(
          children: [
            d.TextFormField(forceErrorText: 'Already taken'),
            d.TextField(),
          ],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NativeUIAppHost(app: app)),
        ),
      );
      await tester.pumpAndSettle();
      final fields = find.byType(EditableText);
      expect(
        tester.getSemantics(fields.first),
        isSemantics(
          isTextField: true,
          validationResult: SemanticsValidationResult.invalid,
        ),
      );
      expect(
        tester.getSemantics(fields.last),
        isSemantics(
          isTextField: true,
          validationResult: SemanticsValidationResult.none,
        ),
      );
    },
  );
}
