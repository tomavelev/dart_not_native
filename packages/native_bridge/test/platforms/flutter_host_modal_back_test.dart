import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/router.dart' as r;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pushHost(
  WidgetTester tester,
  d.Widget body, {
  bool systemBack = true,
}) async {
  final key = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: key,
      home: const Scaffold(body: Text('Home')),
    ),
  );
  key.currentState!.push(
    MaterialPageRoute<void>(
      builder: (_) =>
          NativeUIAppHost(app: d.hostApp(body), systemBack: systemBack),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final named in [false, true]) {
    final kind = named ? 'named' : 'pushed';
    testWidgets('a hidden tab keeps its $kind page on Back', (tester) async {
      final key = d.GlobalKey<d.NavigatorState>();
      final index = d.ValueNotifier(1);
      addTearDown(index.dispose);
      final tab = named
          ? d.MaterialApp(
              navigatorKey: key,
              routes: {
                '/': (d.BuildContext _) => const d.Text('List'),
                '/edit': (d.BuildContext _) => const d.Text('Editor'),
              },
            )
          : d.MaterialApp(navigatorKey: key, home: const d.Text('List'));
      await pushHost(
        tester,
        d.ValueListenableBuilder<int>(
          valueListenable: index,
          builder: (_, selected, _) => d.IndexedStack(
            index: selected,
            children: [const d.Text('Visible'), tab],
          ),
        ),
      );
      if (named) {
        key.currentState!.pushNamed<void>('/edit');
      } else {
        key.currentState!.push<void>(
          d.MaterialPageRoute<void>(builder: (_) => const d.Text('Editor')),
        );
      }
      await tester.pumpAndSettle();
      expect(find.text('Editor'), findsOneWidget);
      index.value = 0;
      await tester.pumpAndSettle();
      expect(find.text('Visible'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
    });
  }

  testWidgets('only the visible named page hears its successful pop', (
    tester,
  ) async {
    final key = d.GlobalKey<d.NavigatorState>();
    final popped = <String>[];
    d.Widget page(String name) => d.PopScope<void>(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) popped.add(name);
      },
      child: d.Text(name),
    );
    await pushHost(
      tester,
      d.MaterialApp(
        navigatorKey: key,
        routes: {
          '/': (d.BuildContext _) => page('List'),
          '/edit': (d.BuildContext _) => page('Editor'),
        },
      ),
    );
    key.currentState!.pushNamed<void>('/edit');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(popped, ['Editor']);
    expect(find.text('List'), findsOneWidget);
  });

  testWidgets('a host can leave Back to Flutter while a bridge page is open', (
    tester,
  ) async {
    final key = d.GlobalKey<d.NavigatorState>();
    await pushHost(
      tester,
      d.MaterialApp(navigatorKey: key, home: const d.Text('List')),
      systemBack: false,
    );
    key.currentState!.push(
      d.MaterialPageRoute<void>(builder: (_) => const d.Text('Inner')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Inner'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('a replaced root does not trap the outer route', (tester) async {
    final key = d.GlobalKey<d.NavigatorState>();
    await pushHost(
      tester,
      d.MaterialApp(navigatorKey: key, home: const d.Text('First')),
    );
    key.currentState!.pushReplacement<void, void>(
      d.MaterialPageRoute<void>(builder: (_) => const d.Text('Replaced')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Replaced'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('Back closes a menu, a bridge page, then the Flutter route', (
    tester,
  ) async {
    final key = d.GlobalKey<d.NavigatorState>();
    await pushHost(
      tester,
      d.MaterialApp(
        navigatorKey: key,
        home: const d.Scaffold(body: d.Text('List')),
      ),
    );
    final result = key.currentState!.push<String>(
      d.MaterialPageRoute<String>(
        builder: (_) => d.Scaffold(
          body: d.PopupMenuButton<int>(
            tooltip: 'Options',
            itemBuilder: (_) => const [
              d.PopupMenuItem(value: 1, child: d.Text('Delete')),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    expect(find.text('Delete'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Delete'), findsNothing);
    expect(find.byTooltip('Options'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('List'), findsOneWidget);
    expect(await result, isNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('router Back respects a page veto before popping a pushed page', (
    tester,
  ) async {
    final allow = d.ValueNotifier(false);
    addTearDown(allow.dispose);
    final calls = <bool>[];
    final router = r.GoRouter(
      routes: [
        r.GoRoute(path: '/', builder: (_, _) => const d.Text('List')),
        r.GoRoute(
          path: '/edit',
          builder: (_, _) => d.ValueListenableBuilder<bool>(
            valueListenable: allow,
            builder: (_, canPop, _) => d.PopScope<void>(
              canPop: canPop,
              onPopInvokedWithResult: (popped, _) => calls.add(popped),
              child: const d.Text('Editor'),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await pushHost(tester, d.MaterialApp.router(routerConfig: router));
    final result = router.push<void>('/edit');
    await tester.pumpAndSettle();
    expect(find.text('Editor'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(calls, [false]);
    expect(find.text('Editor'), findsOneWidget);
    allow.value = true;
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('List'), findsOneWidget);
    expect(calls, [false, true]);
    await result;
  });

  testWidgets('Back on a named page stays within the host', (tester) async {
    final key = d.GlobalKey<d.NavigatorState>();
    await pushHost(
      tester,
      d.MaterialApp(
        navigatorKey: key,
        routes: {
          '/': (d.BuildContext _) => const d.Text('List'),
          '/details': (d.BuildContext _) => const d.Text('Details'),
        },
      ),
    );
    final result = key.currentState!.pushNamed<void>('/details');
    await tester.pumpAndSettle();
    expect(find.text('Details'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('List'), findsOneWidget);
    await result;
  });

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
