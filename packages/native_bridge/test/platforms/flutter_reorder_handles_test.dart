import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as dnn;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a reversed list keeps move and tap on the named row', (
    tester,
  ) async {
    final moves = <(int, int)>[];
    var taps = 0;
    var removals = 0;
    final app = dnn.hostApp(
      dnn.ReorderableListView.builder(
        reverse: true,
        itemCount: 3,
        onReorderItem: (from, to) => moves.add((from, to)),
        itemBuilder: (_, i) => dnn.ListTile(
          key: dnn.ValueKey(i),
          title: dnn.Text('Item $i'),
          selected: i == 0,
          onTap: () => taps++,
          trailing: dnn.IconButton(
            tooltip: 'Remove $i',
            icon: const dnn.Icon(dnn.Icons.remove_circle_outline),
            onPressed: () => removals++,
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: NativeUIAppHost(app: app))),
    );
    await tester.pumpAndSettle();
    final first = find.text('Item 0');
    expect(
      tester.getCenter(first).dy,
      greaterThan(tester.getCenter(find.text('Item 1')).dy),
    );
    final strings = WidgetsLocalizations.of(tester.element(first));
    final up = CustomSemanticsAction(label: strings.reorderItemUp);
    final end = CustomSemanticsAction(label: strings.reorderItemToEnd);
    expect(
      tester.getSemantics(first),
      isSemantics(
        label: 'Item 0',
        isSelected: true,
        hasTapAction: true,
        customActions: [up, end],
      ),
    );
    final item = find.semantics.byLabel('Item 0');
    tester.semantics.customAction(item, up);
    await tester.pumpAndSettle();
    expect(moves, [(0, 1)]);
    expect(taps, 0);
    expect(removals, 0);
    tester.semantics.tap(item);
    await tester.pumpAndSettle();
    expect(taps, 1);
    final remove = find.byTooltip('Remove 0');
    expect(
      tester.getSemantics(remove),
      isSemantics(hasTapAction: true, customActions: []),
    );
    await tester.tap(remove);
    expect(removals, 1);
    expect(taps, 1);
  });

  testWidgets(
    'only rows with enabled handles expose localized reorder actions',
    (tester) async {
      final moves = <(int, int)>[];
      final app = dnn.hostApp(
        dnn.ReorderableListView.builder(
          buildDefaultDragHandles: false,
          itemCount: 4,
          onReorderItem: (from, to) => moves.add((from, to)),
          itemBuilder: (_, i) => dnn.ListTile(
            key: dnn.ValueKey(i),
            title: dnn.Text('Module $i'),
            trailing: dnn.Row(
              mainAxisSize: dnn.MainAxisSize.min,
              children: [
                dnn.IconButton(
                  icon: const dnn.Icon(dnn.Icons.remove_circle_outline),
                  tooltip: 'Remove $i',
                  onPressed: () {},
                ),
                if (i != 2)
                  dnn.ReorderableDragStartListener(
                    index: i,
                    enabled: i != 1,
                    child: const dnn.Icon(dnn.Icons.drag_handle),
                  ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NativeUIAppHost(app: app)),
        ),
      );
      await tester.pumpAndSettle();
      final strings = WidgetsLocalizations.of(
        tester.element(find.text('Module 0')),
      );
      final down = CustomSemanticsAction(label: strings.reorderItemDown);
      final end = CustomSemanticsAction(label: strings.reorderItemToEnd);
      final up = CustomSemanticsAction(label: strings.reorderItemUp);
      final start = CustomSemanticsAction(label: strings.reorderItemToStart);
      void check(int i, List<CustomSemanticsAction> actions) {
        expect(
          tester.getSemantics(find.text('Module $i')),
          isSemantics(label: 'Module $i', customActions: actions),
        );
      }

      expect(
        tester.getSemantics(find.byTooltip('Remove 0')),
        isSemantics(isButton: true, hasTapAction: true, customActions: []),
      );
      check(0, [down, end]);
      check(1, []);
      check(2, []);
      check(3, [start, up]);
      for (final action in [down, end]) {
        tester.semantics.customAction(
          find.semantics.byLabel('Module 0'),
          action,
        );
        await tester.pumpAndSettle();
      }
      for (final action in [up, start]) {
        tester.semantics.customAction(
          find.semantics.byLabel('Module 3'),
          action,
        );
        await tester.pumpAndSettle();
      }
      expect(moves, [(0, 1), (0, 3), (3, 2), (3, 0)]);
    },
  );

  testWidgets('horizontal RTL actions use the legacy insertion index', (
    tester,
  ) async {
    final moves = <(int, int)>[];
    final app = dnn.hostApp(
      dnn.Directionality(
        textDirection: dnn.TextDirection.rtl,
        child: dnn.ReorderableListView(
          scrollDirection: dnn.Axis.horizontal,
          onReorder: (from, to) => moves.add((from, to)),
          children: [
            for (var i = 0; i < 3; i++)
              dnn.SizedBox(
                key: dnn.ValueKey(i),
                width: 100,
                child: dnn.Text('Item $i'),
              ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(MaterialApp(home: NativeUIAppHost(app: app)));
    await tester.pumpAndSettle();
    final item = find.text('Item 1');
    expect(Directionality.of(tester.element(item)), TextDirection.rtl);
    final strings = WidgetsLocalizations.of(tester.element(item));
    final left = CustomSemanticsAction(label: strings.reorderItemLeft);
    expect(
      tester.getSemantics(item),
      isSemantics(
        customActions: [
          CustomSemanticsAction(label: strings.reorderItemToStart),
          CustomSemanticsAction(label: strings.reorderItemRight),
          left,
          CustomSemanticsAction(label: strings.reorderItemToEnd),
        ],
      ),
    );
    tester.semantics.customAction(find.semantics.byLabel('Item 1'), left);
    await tester.pumpAndSettle();
    expect(moves, [(1, 3)]);
  });

  testWidgets('a custom handle starts immediately on touch, the row does not', (
    tester,
  ) async {
    final moves = <(int, int)>[];
    final app = dnn.hostApp(
      dnn.ReorderableListView.builder(
        buildDefaultDragHandles: false,
        itemCount: 3,
        onReorderItem: (from, to) => moves.add((from, to)),
        itemBuilder: (_, i) => dnn.ListTile(
          key: dnn.ValueKey('row-$i'),
          title: dnn.Text('Item $i'),
          trailing: i == 2
              ? dnn.ReorderableDragStartListener(
                  index: i,
                  child: const dnn.Text('Drag'),
                )
              : i == 1
              ? dnn.ReorderableDelayedDragStartListener(
                  index: i,
                  child: const dnn.Text('Hold'),
                )
              : null,
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NativeUIAppHost(app: app)),
      ),
    );
    await tester.pumpAndSettle();
    final offset =
        tester.getCenter(find.text('Item 0')) -
        tester.getCenter(find.text('Item 2'));
    await tester.drag(find.text('Item 2'), offset);
    await tester.pumpAndSettle();
    expect(moves, isEmpty);
    await tester.drag(find.text('Hold'), offset / 2);
    await tester.pumpAndSettle();
    expect(moves, isEmpty);
    final hold = await tester.startGesture(tester.getCenter(find.text('Hold')));
    await tester.pump(const Duration(milliseconds: 600));
    await hold.moveBy(offset / 2);
    await tester.pump();
    await hold.up();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 200));
    expect(moves, [(1, 0)]);
    await tester.drag(find.text('Drag'), offset);
    await tester.pumpAndSettle();
    expect(moves, [(1, 0), (2, 0)]);
    await tester.pump(const Duration(milliseconds: 200));
  });
}
