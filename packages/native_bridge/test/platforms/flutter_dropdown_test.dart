import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
