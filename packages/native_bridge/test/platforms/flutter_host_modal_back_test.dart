import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pushHost(WidgetTester tester, d.Widget body) async {
  final key = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: key,
      home: const Scaffold(body: Text('Home')),
    ),
  );
  key.currentState!.push(
    MaterialPageRoute<void>(
      builder: (_) => NativeUIAppHost(app: d.hostApp(body)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Back cancels the hosted menu before leaving its Flutter route', (
    tester,
  ) async {
    int canceled = 0;
    int? selected;
    await pushHost(
      tester,
      d.Scaffold(
        appBar: d.AppBar(
          title: const d.Text('Details'),
          actions: [
            d.PopupMenuButton<int>(
              tooltip: 'Options',
              onCanceled: () => canceled++,
              onSelected: (value) => selected = value,
              itemBuilder: (_) => const [
                d.PopupMenuItem(value: 1, child: d.Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    expect(find.text('Delete'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Details'), findsOneWidget);
    expect(find.text('Delete'), findsNothing);
    expect(canceled, 1);
    expect(selected, isNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets(
    'a locked dialog consumes Back and still closes from its action',
    (tester) async {
      await pushHost(
        tester,
        d.Scaffold(
          body: d.Builder(
            builder: (context) => d.TextButton(
              onPressed: () => d.showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (dialog) => d.AlertDialog(
                  title: const d.Text('Confirm'),
                  actions: [
                    d.TextButton(
                      onPressed: () => d.Navigator.pop(dialog),
                      child: const d.Text('Close'),
                    ),
                  ],
                ),
              ),
              child: const d.Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Confirm'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm'), findsNothing);
      expect(find.text('Open'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
    },
  );

  testWidgets('a Flutter route above a hosted menu gets Back first', (
    tester,
  ) async {
    await pushHost(
      tester,
      d.Scaffold(
        body: d.PopupMenuButton<int>(
          tooltip: 'Menu',
          itemBuilder: (_) => const [
            d.PopupMenuItem(value: 1, child: d.Text('Item')),
          ],
        ),
      ),
    );
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(NativeUIAppHost));
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Cover')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Cover'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Item'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Item'), findsNothing);
    expect(find.byTooltip('Menu'), findsOneWidget);
  });
}
