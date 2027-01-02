import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const counter = d.Padding(
    padding: d.EdgeInsetsDirectional.only(end: 16),
    child: d.Center(child: d.Text('Synced 500/600')),
  );

  testWidgets('a mounted app bar counter follows the trailing edge', (
    tester,
  ) async {
    final app = d.hostApp(counter);
    for (final direction in [
      TextDirection.rtl,
      TextDirection.ltr,
      TextDirection.rtl,
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: direction,
            child: Scaffold(
              appBar: AppBar(actions: [NativeUIAppHost(app: app)]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final bar = tester.getRect(find.byType(AppBar));
      final text = tester.getRect(find.text('Synced 500/600'));
      expect(
        direction == TextDirection.rtl
            ? text.left - bar.left
            : bar.right - text.right,
        16,
      );
    }
  });

  testWidgets('an app builder can override its locale inside a host', (
    tester,
  ) async {
    final app = d.hostApp(
      d.MaterialApp(
        locale: const d.Locale('ar'),
        builder: (context, child) => d.Directionality(
          textDirection: d.TextDirection.ltr,
          child: child!,
        ),
        home: const d.Row(children: [d.Text('First'), d.Text('Last')]),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NativeUIAppHost(app: app)),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text('First')).dx,
      lessThan(tester.getCenter(find.text('Last')).dx),
    );
  });

  testWidgets('one host inherits RTL while a sibling explicitly requests LTR', (
    tester,
  ) async {
    const row = d.Row(
      children: [
        d.Padding(
          padding: d.EdgeInsetsDirectional.only(end: 6),
          child: d.Icon(d.Icons.cloud_upload_outlined, size: 18),
        ),
        d.Text('Tea'),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Column(
              children: [
                NativeUIAppHost(app: d.hostApp(row)),
                NativeUIAppHost(
                  app: d.hostApp(
                    const d.Directionality(
                      textDirection: d.TextDirection.ltr,
                      child: row,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final icons = find.byIcon(Icons.cloud_upload_outlined);
    final labels = find.text('Tea');
    expect(
      tester.getTopLeft(icons.first).dx - tester.getTopRight(labels.first).dx,
      6,
    );
    expect(
      tester.getTopLeft(labels.last).dx - tester.getTopRight(icons.last).dx,
      6,
    );
  });
}
