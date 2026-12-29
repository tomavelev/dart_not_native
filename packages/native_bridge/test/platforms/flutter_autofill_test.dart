import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'a replacement controller at the same version clears old credentials',
    (tester) async {
      final login = d.TextEditingController();
      final register = d.TextEditingController();
      addTearDown(login.dispose);
      addTearDown(register.dispose);
      var active = login;
      final app = d.hostApp(
        d.StatefulBuilder(
          builder: (context, setState) {
            return d.Column(
              children: [
                d.TextFormField(
                  key: const d.Key('password'),
                  controller: active,
                  obscureText: true,
                ),
                d.TextButton(
                  onPressed: () => setState(() => active = register),
                  child: const d.Text('Register'),
                ),
              ],
            );
          },
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NativeUIAppHost(app: app)),
        ),
      );
      final field = find.byType(TextField);
      await tester.enterText(field, 'previous');
      expect(login.text, 'previous');
      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      expect(register.text, isEmpty);
    },
  );

  testWidgets('grouped form fields keep hints and the suffix action label', (
    tester,
  ) async {
    var taps = 0;
    final app = d.hostApp(
      d.AutofillGroup(
        child: d.Column(
          children: [
            const d.TextField(
              autofillHints: [d.AutofillHints.username, d.AutofillHints.email],
            ),
            d.TextFormField(
              obscureText: true,
              autofillHints: const [d.AutofillHints.newPassword],
              decoration: d.InputDecoration(
                suffixIcon: d.Padding(
                  padding: const d.EdgeInsets.all(4),
                  child: d.IconButton(
                    tooltip: 'Show password',
                    icon: const d.Icon(d.Icons.visibility),
                    onPressed: () => taps++,
                  ),
                ),
              ),
            ),
            const d.TextField(autofillHints: null),
            const d.TextField(),
          ],
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NativeUIAppHost(app: app)),
      ),
    );
    final fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .toList();
    expect(fields[0].autofillHints, [
      AutofillHints.username,
      AutofillHints.email,
    ]);
    expect(fields[1].autofillHints, [AutofillHints.newPassword]);
    expect(fields[1].obscureText, isTrue);
    expect(fields[2].autofillHints, isNull);
    expect(fields[3].autofillHints, isEmpty);
    final group = AutofillGroup.maybeOf(
      tester.element(find.byType(TextField).first),
    );
    expect(group, isNotNull);
    expect(
      AutofillGroup.maybeOf(tester.element(find.byType(TextField).at(1))),
      same(group),
    );
    await tester.tap(find.byTooltip('Show password'));
    expect(taps, 1);
  });
}
