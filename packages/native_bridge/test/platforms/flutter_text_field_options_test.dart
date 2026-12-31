import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> showField(WidgetTester tester, d.Widget field) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NativeUIAppHost(app: d.hostApp(field))),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Go sends the current value once and closes the keyboard', (
    tester,
  ) async {
    final submissions = <String>[];
    await showField(
      tester,
      d.TextField(
        textInputAction: d.TextInputAction.go,
        onSubmitted: submissions.add,
      ),
    );
    final field = find.byType(TextField);
    await tester.enterText(field, 'ABC');
    expect(tester.widget<TextField>(field).textInputAction, TextInputAction.go);
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();
    expect(submissions, ['ABC']);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('validation keeps the decoration error line limit', (
    tester,
  ) async {
    final key = d.GlobalKey<d.FormState>();
    await showField(
      tester,
      d.Form(
        key: key,
        child: d.TextFormField(
          decoration: const d.InputDecoration(errorMaxLines: 3),
          validator: (_) => 'First\nSecond\nThird',
        ),
      ),
    );
    expect(key.currentState!.validate(), isFalse);
    await tester.pumpAndSettle();
    final decoration = tester
        .widget<TextField>(find.byType(TextField))
        .decoration!;
    expect(decoration.errorText, 'First\nSecond\nThird');
    expect(decoration.errorMaxLines, 3);
  });

  testWidgets('an ordinary field keeps the default action and error layout', (
    tester,
  ) async {
    await showField(tester, const d.TextField());
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.textInputAction, TextInputAction.done);
    expect(field.decoration!.errorMaxLines, isNull);
  });

  testWidgets('a nonpositive error line limit falls back to the default', (
    tester,
  ) async {
    await showField(
      tester,
      const d.TextField(
        decoration: d.InputDecoration(errorText: 'Required', errorMaxLines: 0),
      ),
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration!.errorMaxLines, isNull);
    expect(find.text('Required'), findsOneWidget);
  });
}
