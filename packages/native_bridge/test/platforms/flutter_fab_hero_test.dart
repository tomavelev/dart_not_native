import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> showButton(
    WidgetTester tester,
    d.FloatingActionButton button,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(child: NativeUIAppHost(app: d.hostApp(button))),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('omitting heroTag preserves Flutter’s default FAB tag', (
    tester,
  ) async {
    await showButton(tester, d.FloatingActionButton(onPressed: () {}));
    expect(
      tester.widget<Hero>(find.byType(Hero)).tag,
      const FloatingActionButton(onPressed: null).heroTag,
    );
  });

  testWidgets('an extended FAB with a null tag skips Hero and still fires', (
    tester,
  ) async {
    var taps = 0;
    await showButton(
      tester,
      d.FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => taps++,
        icon: const d.Icon(d.Icons.add),
        label: const d.Text('Add item'),
      ),
    );
    expect(find.byType(Hero), findsNothing);
    await tester.tap(find.text('Add item'));
    expect(taps, 1);
  });

  testWidgets('an icon FAB can opt out of Hero', (tester) async {
    await showButton(
      tester,
      d.FloatingActionButton(heroTag: null, onPressed: () {}),
    );
    expect(find.byType(Hero), findsNothing);
  });

  testWidgets('a custom tag reaches the Flutter Hero', (tester) async {
    await showButton(
      tester,
      d.FloatingActionButton.extended(
        heroTag: 'new-list',
        onPressed: () {},
        label: const d.Text('New list'),
      ),
    );
    expect(tester.widget<Hero>(find.byType(Hero)).tag, 'new-list');
  });
}
