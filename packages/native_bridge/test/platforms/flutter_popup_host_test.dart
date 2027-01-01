import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Tab stays inside a nested menu until selection', (tester) async {
    final selected = <int>[];
    final app = d.hostApp(
      d.Column(
        mainAxisSize: d.MainAxisSize.min,
        children: [
          d.TextButton(onPressed: () {}, child: const d.Text('Before')),
          d.PopupMenuButton<int>(
            tooltip: 'Choose',
            onSelected: selected.add,
            itemBuilder: (_) => const [
              d.PopupMenuItem(value: 1, child: d.Text('First')),
              d.PopupMenuItem(value: 2, child: d.Text('Second')),
            ],
          ),
          d.TextButton(onPressed: () {}, child: const d.Text('After')),
        ],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: NativeUIAppHost(app: app))),
    );
    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    // Tab past the first button and open the menu from the keyboard.
    await press(LogicalKeyboardKey.tab);
    await press(LogicalKeyboardKey.tab);
    await press(LogicalKeyboardKey.enter);
    expect(find.text('First'), findsOneWidget);
    for (final label in ['First', 'Second', 'First']) {
      await press(LogicalKeyboardKey.tab);
      expect(Focus.of(tester.element(find.text(label))).hasFocus, isTrue);
    }
    await press(LogicalKeyboardKey.enter);
    expect(selected, [1]);
    expect(find.text('First'), findsNothing);
  });

  testWidgets(
    'nested list tile menus anchor to the pressed button in a scrolling host',
    (tester) async {
      final selected = <int>[];
      var taps = 0;
      final app = d.hostApp(
        d.Column(
          mainAxisSize: d.MainAxisSize.min,
          children: [
            for (var i = 0; i < 2; i++)
              d.ListTile(
                title: d.Text('List $i'),
                subtitle: const d.Text('1 item'),
                onTap: () => taps++,
                trailing: d.PopupMenuButton<int>(
                  tooltip: 'Options $i',
                  onSelected: selected.add,
                  itemBuilder: (_) => [
                    d.PopupMenuItem(value: i, child: d.Text('Rename $i')),
                  ],
                ),
              ),
          ],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(children: [NativeUIAppHost(app: app)]),
          ),
        ),
      );
      final trigger = find.byTooltip('Options 1');
      final before = tester.getRect(trigger);
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getRect(trigger), before);
      expect(
        tester.getTopLeft(find.text('Rename 1')).dy,
        greaterThanOrEqualTo(before.bottom),
      );
      await tester.tap(find.text('Rename 1'));
      await tester.pumpAndSettle();
      expect(selected, [1]);
      expect(taps, 0);
      await tester.tap(find.byTooltip('Options 0'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 400));
      await tester.pumpAndSettle();
      expect(find.text('Rename 0'), findsNothing);
      expect(selected, [1]);
      await tester.tap(find.text('List 0'));
      expect(taps, 1);
    },
  );

  testWidgets('checked popup rows expose their state and action together', (
    tester,
  ) async {
    final selected = <int>[];
    final app = d.hostApp(
      d.PopupMenuButton<int>(
        initialValue: 1,
        onSelected: selected.add,
        itemBuilder: (_) => const [
          d.CheckedPopupMenuItem(
            value: 1,
            checked: true,
            child: d.Text('City'),
          ),
          d.CheckedPopupMenuItem(value: 2, child: d.Text('Cottage')),
          d.CheckedPopupMenuItem(
            value: 3,
            enabled: false,
            checked: true,
            child: d.Text('Unavailable'),
          ),
          d.PopupMenuItem(value: 4, child: d.Text('New household')),
        ],
        child: const d.Text('Switch'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NativeUIAppHost(app: app)),
      ),
    );
    await tester.tap(find.text('Switch'));
    await tester.pumpAndSettle();

    // City and Unavailable each have one tick, including the initial row.
    expect(find.byIcon(Icons.check), findsNWidgets(2));
    for (final name in ['City', 'Cottage', 'Unavailable']) {
      final enabled = name != 'Unavailable';
      expect(find.semantics.byLabel(name), findsOne);
      expect(
        tester.getSemantics(find.text(name)),
        isSemantics(
          label: name,
          hasCheckedState: true,
          isChecked: name != 'Cottage',
          hasEnabledState: true,
          isEnabled: enabled,
          hasTapAction: enabled,
        ),
      );
    }
    expect(
      tester.getSemantics(find.text('New household')),
      isSemantics(hasCheckedState: false, hasTapAction: true),
    );
    tester.semantics.tap(find.semantics.byLabel('Cottage'));
    await tester.pumpAndSettle();
    expect(selected, [2]);
  });

  testWidgets('a custom popup child has a tooltip', (tester) async {
    final app = d.hostApp(
      d.PopupMenuButton<int>(
        tooltip: 'Filter tasks',
        itemBuilder: (_) => const [],
        child: const d.Text('All tasks'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Center(child: NativeUIAppHost(app: app)),
      ),
    );
    expect(find.byTooltip('Filter tasks'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('All tasks')),
      isSemantics(isButton: true, hasTapAction: true),
    );
  });

  testWidgets(
    'a menu hosted in an app bar opens outside the toolbar and handles Back',
    (tester) async {
      final selected = <int>[];
      var canceled = 0;
      final app = d.hostApp(
        d.PopupMenuButton<int>(
          initialValue: 1,
          onSelected: selected.add,
          onCanceled: () => canceled++,
          itemBuilder: (_) => const [
            d.PopupMenuItem(value: 1, child: d.Text('First')),
            d.PopupMenuItem(value: 2, child: d.Text('Second')),
          ],
          child: const d.Padding(
            padding: d.EdgeInsets.all(12),
            child: d.Text('Filter'),
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(actions: [NativeUIAppHost(app: app)]),
            body: const Text('Page'),
          ),
        ),
      );
      final trigger = find.text('Filter');
      final before = tester.getRect(trigger);
      Future<void> open() async {
        await tester.tap(trigger);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tester.getRect(trigger), before);
        expect(find.text('First'), findsOneWidget);
        expect(
          tester.getCenter(find.text('Second')).dy,
          greaterThan(before.bottom),
        );
      }

      await open();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(canceled, 1);
      expect(selected, isEmpty);
      expect(find.text('Second'), findsNothing);
      expect(find.text('Page'), findsOneWidget);
      await open();
      await tester.tap(find.text('Second'));
      await tester.pumpAndSettle();
      expect(selected, [2]);
      expect(find.text('Second'), findsNothing);
      await open();
      await tester.tapAt(const Offset(20, 300));
      await tester.pumpAndSettle();
      expect(canceled, 2);
      expect(find.text('Second'), findsNothing);
    },
  );

  testWidgets(
    'a bottom trigger opens above and a tall menu scrolls on a small screen',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(240, 260));
      int? selected;
      final app = d.hostApp(
        d.PopupMenuButton<int>(
          tooltip: 'Actions',
          onSelected: (value) => selected = value,
          itemBuilder: (_) => [
            for (var i = 0; i < 10; i++)
              d.PopupMenuItem(value: i, child: d.Text('Option $i')),
          ],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomLeft,
              child: NativeUIAppHost(app: app),
            ),
          ),
        ),
      );
      await tester.tap(find.byTooltip('Actions'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Option 0')).dy,
        greaterThanOrEqualTo(0),
      );
      final last = find.text('Option 9');
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      await tester.tap(last);
      await tester.pumpAndSettle();
      expect(selected, 9);
    },
  );

  testWidgets('the popup stays above the keyboard', (tester) async {
    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    final app = d.hostApp(
      d.PopupMenuButton<int>(
        tooltip: 'Choose',
        itemBuilder: (_) => [
          for (var i = 0; i < 4; i++)
            d.PopupMenuItem(value: i, child: d.Text('Item $i')),
        ],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: NativeUIAppHost(app: app)),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Choose'));
    await tester.pumpAndSettle();
    final keyboardTop = tester.getSize(find.byType(Scaffold)).height - 300;
    expect(tester.getBottomLeft(find.text('Item 3')).dy, lessThan(keyboardTop));
  });
}
