import 'package:dart_not_native/core.dart' show DSCard, UIBuilder;
import 'package:dart_not_native/material.dart' show FlutterUIRenderer, NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (requested, expected) in [
    (d.Clip.hardEdge, Clip.hardEdge),
    (d.Clip.antiAliasWithSaveLayer, Clip.antiAliasWithSaveLayer),
  ]) {
    testWidgets('a custom card preserves $requested', (tester) async {
      final app = d.hostApp(
        d.Card.filled(
          color: const d.Color(0xff123456),
          clipBehavior: requested,
          margin: d.EdgeInsets.zero,
          child: const d.Text('Body'),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: NativeUIAppHost(app: app))),
      );
      final surface = tester.widget<Container>(
        find.ancestor(
          of: find.text('Body'),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Container &&
                widget.decoration is BoxDecoration &&
                (widget.decoration! as BoxDecoration).color ==
                    const Color(0xff123456),
          ),
        ),
      );
      expect(surface.clipBehavior, expected);
    });
  }

  testWidgets('a design-system card retains its title and padding', (
    tester,
  ) async {
    final renderer = FlutterUIRenderer();
    addTearDown(renderer.dispose);
    await renderer.render(
      DSCard.outlined(
        title: 'Title',
        content: UIBuilder.text('Body'),
        padding: 9,
      ),
    );
    await tester.pumpWidget(MaterialApp(home: Builder(builder: renderer.build)));
    final card = tester.widget<Card>(find.byType(Card));
    expect(card.margin, isNull);
    expect((card.child! as Padding).padding, const EdgeInsets.all(9));
    expect(
      tester.getBottomLeft(find.text('Title')).dy,
      lessThan(tester.getTopLeft(find.text('Body')).dy),
    );
  });

  testWidgets('a grid card passes the full inner cell to its tap target', (
    tester,
  ) async {
    var taps = 0;
    final app = d.hostApp(
      d.GridView.extent(
        maxCrossAxisExtent: 180,
        padding: const d.EdgeInsets.all(12),
        crossAxisSpacing: 12,
        children: [
          d.Card(
            clipBehavior: d.Clip.antiAlias,
            child: d.InkWell(
              onTap: () => taps++,
              child: d.Column(
                mainAxisAlignment: d.MainAxisAlignment.center,
                children: [d.Text('Home')],
              ),
            ),
          ),
        ],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            height: 320,
            child: NativeUIAppHost(app: app),
          ),
        ),
      ),
    );
    // Two 142px cells, each with a single 4px margin.
    expect(
      tester.getRect(find.byType(InkWell)),
      const Rect.fromLTWH(16, 16, 134, 134),
    );
    expect(tester.getCenter(find.text('Home')), const Offset(83, 83));
    expect(tester.widget<Card>(find.byType(Card)).clipBehavior, Clip.antiAlias);
    await tester.tapAt(const Offset(83, 142));
    expect(taps, 1);
  });
}
