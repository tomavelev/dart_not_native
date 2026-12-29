import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Next advances one field and submits the current value once', (
    tester,
  ) async {
    final submitted = <String>[];
    final app = d.hostApp(
      d.AutofillGroup(
        child: d.Column(
          mainAxisSize: d.MainAxisSize.min,
          children: [
            d.TextFormField(
              textInputAction: d.TextInputAction.next,
              onFieldSubmitted: submitted.add,
            ),
            const d.TextFormField(obscureText: true),
          ],
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              Checkbox(value: false, onChanged: (_) {}),
              NativeUIAppHost(app: app),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.first, 'test@example.com');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(submitted, ['test@example.com']);
    expect(tester.widget<TextField>(fields.last).focusNode!.hasFocus, isTrue);
  });
}
