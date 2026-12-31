import 'dart:convert';

import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> mount(WidgetTester tester, d.Widget body) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 320,
          height: 240,
          child: NativeUIAppHost(app: d.hostApp(body)),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a second incoming row appears without scrolling', (
    tester,
  ) async {
    var count = 1;
    late void Function() receive;
    await mount(
      tester,
      d.StatefulBuilder(
        builder: (_, update) {
          receive = () => update(() => count++);
          return d.ListView.builder(
            reverse: true,
            itemCount: count,
            itemBuilder: (_, i) =>
                d.ListTile(title: d.Text('message ${count - i}')),
          );
        },
      ),
    );
    expect(find.text('message 1'), findsOneWidget);
    receive();
    await tester.pumpAndSettle();
    expect(find.text('message 2'), findsOneWidget);
    expect(find.text('message 1'), findsOneWidget);
  });

  for (final fixed in [false, true]) {
    testWidgets(
      'a chat growing as a dialog closes keeps earlier rows (fixed: $fixed)',
      (tester) async {
        var count = 1;
        await mount(
          tester,
          d.MaterialApp(
            home: d.StatefulBuilder(
              builder: (context, update) => d.Column(
                children: [
                  d.Expanded(
                    child: d.ListView.builder(
                      reverse: true,
                      itemExtent: fixed ? 40 : null,
                      itemCount: count,
                      itemBuilder: (_, i) => d.SizedBox(
                        height: 40,
                        child: d.Text('message ${count - i}'),
                      ),
                    ),
                  ),
                  d.TextButton(
                    onPressed: () async {
                      await d.showDialog<void>(
                        context: context,
                        builder: (context) => d.Dialog(
                          child: d.TextButton(
                            onPressed: () => d.Navigator.of(context).pop(),
                            child: const d.Text('Confirm'),
                          ),
                        ),
                      );
                      update(() => count++);
                    },
                    child: const d.Text('Send'),
                  ),
                ],
              ),
            ),
          ),
        );
        expect(find.text('message 1'), findsOneWidget);
        await tester.tap(find.text('Send'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();
        expect(find.text('message 2'), findsOneWidget);
        expect(find.text('message 1'), findsOneWidget);
      },
    );
  }

  testWidgets('pinching a viewer scales its child', (tester) async {
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
    await mount(
      tester,
      d.Center(
        child: d.InteractiveViewer(
          maxScale: 5,
          child: d.Image.memory(bytes, width: 200, height: 200),
        ),
      ),
    );
    final image = find.byType(Image);
    final provider = tester.widget<Image>(image).image;
    final before = tester.getRect(image);
    final left = await tester.startGesture(before.center - const Offset(3, 0));
    final right = await tester.startGesture(before.center + const Offset(3, 0));
    for (var i = 0; i < 6; i++) {
      await left.moveBy(const Offset(-10, 0));
      await right.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
    expect(tester.widget<Image>(image).image, same(provider));
    expect(
      tester.getTopRight(image).dx - tester.getTopLeft(image).dx,
      greaterThan(before.width),
    );
  });

  testWidgets(
    'a multiline composer grows from one to four lines then scrolls',
    (tester) async {
      await mount(
        tester,
        const d.Column(children: [d.TextField(minLines: 1, maxLines: 4)]),
      );
      final field = find.byType(TextField);
      final input = tester.widget<TextField>(field);
      expect(input.minLines, 1);
      expect(input.maxLines, 4);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).textInputAction,
        TextInputAction.newline,
      );
      final initial = tester.getSize(field).height;
      await tester.enterText(field, 'one\ntwo\nthree\nfour');
      await tester.pumpAndSettle();
      final full = tester.getSize(field).height;
      expect(full, greaterThan(initial));
      await tester.enterText(field, 'one\ntwo\nthree\nfour\nfive');
      await tester.pumpAndSettle();
      expect(tester.getSize(field).height, full);
    },
  );

  testWidgets(
    'short reversed conversation starts with index zero at the bottom',
    (tester) async {
      await mount(
        tester,
        d.ListView.builder(
          reverse: true,
          itemCount: 3,
          itemBuilder: (_, i) =>
              d.SizedBox(height: 40, child: d.Text('row $i')),
        ),
      );
      expect(tester.getTopLeft(find.text('row 0')).dy, 200);
      expect(tester.getTopLeft(find.text('row 2')).dy, 120);
    },
  );

  testWidgets('an initially empty reversed chat shows incoming rows', (
    tester,
  ) async {
    var count = 0;
    late void Function(int) replace;
    await mount(
      tester,
      d.StatefulBuilder(
        builder: (_, update) {
          replace = (next) => update(() => count = next);
          return d.ListView.builder(
            reverse: true,
            itemCount: count,
            itemBuilder: (_, i) =>
                d.SizedBox(height: 40, child: d.Text('row $i')),
          );
        },
      ),
    );
    expect(find.text('row 0'), findsNothing);
    for (final size in [2, 100]) {
      replace(size);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('row 0')).dy, 200);
      expect(tester.getTopLeft(find.text('row 1')).dy, 160);
      replace(0);
      await tester.pumpAndSettle();
      expect(find.text('row 0'), findsNothing);
    }
  });

  testWidgets('paging beyond 60 rows preserves the reading position', (
    tester,
  ) async {
    final controller = d.ScrollController();
    addTearDown(controller.dispose);
    var count = 30;
    late void Function() older;
    await mount(
      tester,
      d.StatefulBuilder(
        builder: (context, update) {
          older = () => update(() => count += 30);
          return d.Column(
            children: [
              d.Expanded(
                child: d.ListView.builder(
                  controller: controller,
                  reverse: true,
                  itemCount: count,
                  itemBuilder: (_, i) =>
                      d.SizedBox(height: 40, child: d.Text('row $i')),
                ),
              ),
            ],
          );
        },
      ),
    );
    for (final n in [30, 60]) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3200));
      await tester.pumpAndSettle();
      expect(controller.position.extentAfter, lessThan(1));
      final row = find.text('row ${n - 1}');
      final top = tester.getTopLeft(row).dy;
      older();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(row).dy, closeTo(top, 1));
    }
  });

  for (final kind in ['measured', 'fixed', 'variable']) {
    testWidgets(
      'reversed $kind list windows older rows and returns to the latest',
      (tester) async {
        final built = <int>{};
        final controller = d.ScrollController();
        addTearDown(controller.dispose);
        double height(int i) => kind == 'fixed' ? 40 : (i.isEven ? 36 : 44);
        await mount(
          tester,
          d.ListView.builder(
            controller: controller,
            reverse: true,
            itemCount: 300,
            padding: const d.EdgeInsets.only(bottom: 12, top: 4),
            itemExtent: kind == 'fixed' ? 40 : null,
            itemExtentBuilder: kind == 'variable'
                ? (index, _) => height(index)
                : null,
            itemBuilder: (_, i) {
              built.add(i);
              return d.SizedBox(height: height(i), child: d.Text('row $i'));
            },
          ),
        );
        expect(built.length, lessThan(100));
        expect(tester.getBottomLeft(find.text('row 0')).dy, 228);
        expect(
          tester.getTopLeft(find.text('row 1')).dy,
          lessThan(tester.getTopLeft(find.text('row 0')).dy),
        );
        await tester.drag(find.byType(Scrollable).first, const Offset(0, 1600));
        await tester.pumpAndSettle();
        expect(controller.offset, greaterThan(0));
        expect(built.any((i) => i >= 35), isTrue);
        controller.jumpTo(0);
        await tester.pumpAndSettle();
        expect(tester.getBottomLeft(find.text('row 0')).dy, 228);
      },
    );
  }

  testWidgets('memory images use a local provider', (tester) async {
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
    await mount(tester, d.Image.memory(bytes, semanticLabel: 'Open photo'));
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<MemoryImage>());
    expect((image.image as MemoryImage).bytes, bytes);
  });

  testWidgets(
    'thumbnail decode sizing is independent of layout and survives rebuilds',
    (tester) async {
      final bytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      );
      await mount(
        tester,
        d.StatefulBuilder(
          builder: (context, update) => d.Column(
            children: [
              d.Image.memory(
                bytes,
                height: 100,
                cacheWidth: 480,
                cacheHeight: 320,
              ),
              d.TextButton(
                onPressed: () => update(() {}),
                child: const d.Text('Refresh'),
              ),
            ],
          ),
        ),
      );
      Image picture() => tester.widget<Image>(find.byType(Image));
      final provider = picture().image as ResizeImage;
      expect(provider.width, 480);
      expect(provider.height, 320);
      expect(picture().height, 100);
      await tester.tap(find.text('Refresh'));
      await tester.pumpAndSettle();
      expect(
        (picture().image as ResizeImage).imageProvider,
        same(provider.imageProvider),
      );
    },
  );
}
