import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/testing.dart' show AppTester;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const runs = d.TextSpan(
    style: d.TextStyle(fontFeatures: [d.FontFeature.tabularFigures()]),
    children: [
      d.TextSpan(text: '10'),
      d.TextSpan(
        style: d.TextStyle(fontFeatures: [d.FontFeature.disable('tnum')]),
        children: [
          d.TextSpan(text: '20'),
          d.TextSpan(
            text: '30',
            style: d.TextStyle(fontFeatures: [d.FontFeature.tabularFigures()]),
          ),
        ],
      ),
    ],
  );

  test('rich digits distinguish inheritance, opt-out and nested opt-in', () {
    final ui = AppTester.widget(const d.Text.rich(runs));
    addTearDown(ui.app.unmount);
    final props = ui.ofType('Text').single.props;
    expect(props['tabularFigures'], isTrue);
    final spans = props['spans'] as List;
    expect((spans.first as Map).containsKey('tabularFigures'), isFalse);
    expect(spans[1]['tabularFigures'], isFalse);
    expect(spans[2]['tabularFigures'], isTrue);
  });

  for (final selectable in [false, true]) {
    testWidgets('Flutter honors run spacing with selectable=$selectable', (
      tester,
    ) async {
      final app = d.hostApp(
        selectable
            ? const d.SelectableText.rich(runs)
            : const d.Text.rich(runs),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NativeUIAppHost(app: app)),
        ),
      );
      final span = selectable
          ? tester.widget<SelectableText>(find.byType(SelectableText)).textSpan!
          : tester.widget<Text>(find.byType(Text)).textSpan! as TextSpan;
      final features = span.children!.map((child) => child.style?.fontFeatures);
      expect(features, const [
        null,
        [FontFeature.disable('tnum')],
        [FontFeature.tabularFigures()],
      ]);
    });
  }

  const style = d.TextStyle(
    fontFeatures: [d.FontFeature.tabularFigures()],
    letterSpacing: 4,
  );

  test('tabular figures inherit and can be disabled', () {
    final ui = AppTester.widget(
      const d.DefaultTextStyle(
        style: style,
        child: d.Column(
          children: [
            d.Text('123'),
            d.Text(
              '456',
              style: d.TextStyle(fontFeatures: [d.FontFeature.disable('tnum')]),
            ),
          ],
        ),
      ),
    );
    addTearDown(ui.app.unmount);
    final texts = ui.ofType('Text');
    expect(texts.first.props['tabularFigures'], isTrue);
    expect(texts.last.props.containsKey('tabularFigures'), isFalse);
    expect(style, isNot(const d.TextStyle(letterSpacing: 4)));
  });

  testWidgets('a selectable code keeps tabular digits and letter spacing', (
    tester,
  ) async {
    final app = d.hostApp(const d.SelectableText('ABC 234', style: style));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NativeUIAppHost(app: app)),
      ),
    );
    final text = tester.widget<SelectableText>(find.byType(SelectableText));
    expect(text.style!.fontFeatures, const [FontFeature.tabularFigures()]);
    expect(text.style!.letterSpacing, 4);
  });
}
