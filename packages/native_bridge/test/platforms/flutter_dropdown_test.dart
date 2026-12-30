import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a dropdown validation error stays in the hint', (tester) async {
    final field = d.DropdownButtonFormField<int>(
      decoration: const d.InputDecoration(labelText: 'Birth year'),
      forceErrorText: 'Choose a birth year',
      items: const [d.DropdownMenuItem(value: 2019, child: d.Text('2019'))],
      onChanged: (_) {},
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(children: [NativeUIAppHost(app: d.hostApp(field))]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.text('Birth year')),
      isSemantics(
        label: 'Birth year',
        hint: 'Choose a birth year',
        isButton: true,
        hasTapAction: true,
      ),
    );
  });

  testWidgets(
    'a dialog dropdown announces its label and current year together',
    (tester) async {
      final field = d.DropdownButtonFormField<int>(
        decoration: const d.InputDecoration(labelText: 'Birth year'),
        initialValue: 2019,
        items: const [
          d.DropdownMenuItem(value: 2019, child: d.Text('2019')),
          d.DropdownMenuItem(value: 2018, child: d.Text('2018')),
        ],
        onChanged: (_) {},
      );
      await tester.pumpWidget(
        MaterialApp(
          home: AlertDialog(
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const TextField(
                    decoration: InputDecoration(labelText: 'Nickname'),
                  ),
                  NativeUIAppHost(app: d.hostApp(field)),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      void expectYear(String year) {
        expect(
          tester.getSemantics(find.text(year)),
          isSemantics(
            label: 'Birth year\n$year',
            isButton: true,
            hasTapAction: true,
            isFocusable: true,
          ),
        );
      }

      expectYear('2019');
      await tester.tap(find.text('2019'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2018').last);
      await tester.pumpAndSettle();
      expectYear('2018');
    },
  );

  testWidgets(
    'a disabled selection stays visible until an avatar row is chosen',
    (tester) async {
      final events = <String?>[];
      final field = d.DropdownButtonFormField<String>(
        initialValue: 'gone',
        items: [
          d.DropdownMenuItem(
            value: 'gone',
            enabled: false,
            onTap: () => events.add('disabled'),
            child: const d.Text('Former member'),
          ),
          d.DropdownMenuItem(
            value: 'alex',
            onTap: () => events.add('tap'),
            child: const d.Row(
              children: [
                d.CircleAvatar(radius: 12, child: d.Text('A')),
                d.Expanded(child: d.Text('Alex')),
              ],
            ),
          ),
        ],
        onChanged: events.add,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NativeUIAppHost(app: d.hostApp(field))),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Former member'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Former member').last);
      await tester.pumpAndSettle();
      expect(events, isEmpty);
      expect(find.text('A').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Alex').last);
      await tester.pumpAndSettle();
      expect(events, ['tap', 'alex']);
      expect(find.text('A').hitTestable(), findsOneWidget);
      expect(find.text('Alex').hitTestable(), findsOneWidget);
    },
  );
}
