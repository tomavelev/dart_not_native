import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as dnn;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
