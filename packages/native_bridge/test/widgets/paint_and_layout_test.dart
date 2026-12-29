import 'package:dart_not_native/testing.dart';
import 'package:dart_not_native/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Painter extends CustomPainter {
  const _Painter(this.tap);
  final VoidCallback tap;
  @override
  void paint(Canvas canvas, Size size) {}
  @override
  bool shouldRepaint(_Painter oldDelegate) => false;
  @override
  SemanticsBuilderCallback get semanticsBuilder =>
      (size) => [
        CustomPainterSemantics(
          key: const ValueKey('slice'),
          rect: Rect.fromLTWH(size.width / 2, 0, 40, 40),
          properties: SemanticsProperties(
            button: true,
            selected: true,
            label: 'Slice',
            onTap: tap,
          ),
        ),
      ];
}

void main() {
  test('theme platform is preserved when restyling and can be overridden', () {
    final theme = ThemeData(platform: TargetPlatform.iOS);
    expect(theme.copyWith().platform, TargetPlatform.iOS);
    expect(
      theme.copyWith(platform: TargetPlatform.android).platform,
      TargetPlatform.android,
    );
  });

  test(
    'painted actions follow the reported size and invoke the painter',
    () async {
      var taps = 0;
      final app = AppTester.widget(
        CustomPaint(
          size: const Size.square(200),
          painter: _Painter(() => taps++),
        ),
      );
      addTearDown(app.app.unmount);
      expect(app.ofType('Positioned').single.props['left'], 100);
      final event = app.ofType('Canvas').single.props['sizeEventId'] as String;
      await app.emit(event, {'width': 300.0, 'height': 300.0});
      expect(app.ofType('Positioned').single.props['left'], 150);
      final props = app.get('slice').props;
      expect(props['semanticLabel'], 'Slice');
      expect(props['selected'], true);
      await app.emit(props['semanticTapEventId'] as String);
      expect(taps, 1);
    },
  );

  test('fractional dimensions remain relative when sent to the renderer', () {
    final app = AppTester.widget(
      const FractionallySizedBox(
        key: ValueKey('bar'),
        widthFactor: 0.25,
        heightFactor: 0.75,
        child: Text('Bar'),
      ),
    );
    addTearDown(app.app.unmount);
    expect(app.get('bar').props, containsPair('widthFactor', 0.25));
    expect(app.get('bar').props, containsPair('heightFactor', 0.75));
  });

  test('a slider provides the spoken selection to native controls', () {
    final app = AppTester.widget(
      Slider(
        value: 0.2,
        onChanged: (_) {},
        semanticFormatterCallback: (v) => '${(v * 5).round()} out of 5',
      ),
    );
    addTearDown(app.app.unmount);
    expect(app.ofType('Slider').single.props['semanticValue'], '1 out of 5');
  });

  test('a modal sheet takes precedence over scaffold feedback', () async {
    final app = AppTester.widget(
      MaterialApp(
        home: Builder(
          builder: (context) => FilledButton(
            key: const ValueKey('open'),
            onPressed: () {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Saved')));
              showModalBottomSheet<void>(
                context: context,
                builder: (_) => const Text('Continue'),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    addTearDown(app.app.unmount);
    await app.tap('open');
    expect(
      app.tree.children!.map((n) => n.type),
      containsAllInOrder(['Snackbar', 'BottomSheet']),
    );
  });
}
