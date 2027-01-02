import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'manual validation preserves an error until the next validation',
    (tester) async {
      final key = d.GlobalKey<d.FormState>();
      final checked = <String?>[];
      final app = d.hostApp(
        d.Form(
          key: key,
          child: d.TextFormField(
            validator: (text) {
              checked.add(text);
              return (text ?? '').trim().isEmpty ? 'Enter a name' : null;
            },
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NativeUIAppHost(app: app)),
        ),
      );
      await tester.enterText(find.byType(TextField), '  ');
      expect(key.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();
      expect(find.text('Enter a name'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Home');
      await tester.pumpAndSettle();
      expect(checked, ['  ']);
      expect(find.text('Enter a name'), findsOneWidget);
      expect(key.currentState!.validate(), isTrue);
      await tester.pumpAndSettle();
      expect(checked, ['  ', 'Home']);
      expect(find.text('Enter a name'), findsNothing);
    },
  );
  testWidgets('a form can still request validation on user interaction', (
    tester,
  ) async {
    final app = d.hostApp(
      d.Form(
        autovalidateMode: d.AutovalidateMode.onUserInteraction,
        child: d.TextFormField(
          validator: (text) =>
              (text ?? '').trim().isEmpty ? 'Enter a name' : null,
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NativeUIAppHost(app: app)),
      ),
    );
    expect(find.text('Enter a name'), findsNothing);
    await tester.enterText(find.byType(TextField), '  ');
    await tester.pumpAndSettle();
    expect(find.text('Enter a name'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Home');
    await tester.pumpAndSettle();
    expect(find.text('Enter a name'), findsNothing);
  });
}
