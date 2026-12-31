import 'dart:ui' show PointerDeviceKind;

import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a mouse region tracks local coordinates, cursor and exit', (
    tester,
  ) async {
    final events = <String>[];
    final points = <d.Offset>[];
    var taps = 0;
    final app = d.hostApp(
      d.MouseRegion(
        cursor: d.SystemMouseCursors.click,
        opaque: false,
        hitTestBehavior: d.HitTestBehavior.translucent,
        onEnter: (_) => events.add('enter'),
        onHover: (event) {
          events.add('hover');
          points.add(event.localPosition);
        },
        onExit: (_) => events.add('exit'),
        child: d.GestureDetector(
          onTap: () => taps++,
          child: const d.SizedBox(
            width: 120,
            height: 80,
            child: d.Text('Hover'),
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Center(child: NativeUIAppHost(app: app)),
      ),
    );
    await tester.pumpAndSettle();
    final region = find.byWidgetPredicate(
      (w) =>
          w is MouseRegion && w.cursor == SystemMouseCursors.click && !w.opaque,
    );
    expect(region, findsOneWidget);
    final rect = tester.getRect(region);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(rect.center);
    await mouse.moveTo(rect.topLeft + const Offset(10, 12));
    await mouse.moveTo(Offset.zero);
    await mouse.removePointer();
    expect(events.first, 'enter');
    expect(events.last, 'exit');
    expect(points.last, const d.Offset(10, 12));
    await tester.tap(find.text('Hover'));
    expect(taps, 1);
  });
}
