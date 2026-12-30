import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Clock extends d.StatefulWidget {
  const _Clock(this.ticks);
  final List<Duration> ticks;
  @override
  d.State<_Clock> createState() => _ClockState();
}

class _ClockState extends d.State<_Clock>
    with d.SingleTickerProviderStateMixin {
  late final ticker = createTicker((elapsed) {
    widget.ticks.add(elapsed);
    if (elapsed == Duration.zero) return;
    setState(() => position = elapsed.inMilliseconds * 60);
  });
  int position = 0;
  @override
  d.Widget build(d.BuildContext context) => d.Column(
    children: [
      d.Slider(
        value: position.toDouble(),
        max: 60000,
        onChanged: (value) => setState(() => position = value.round()),
      ),
      d.TextButton(
        onPressed: () {
          if (ticker.isActive) {
            ticker.stop();
          } else {
            ticker.start();
          }
        },
        child: const d.Text('Toggle'),
      ),
    ],
  );
}

Widget host(d.Widget body) => MaterialApp(
  home: Scaffold(body: NativeUIAppHost(app: d.hostApp(body))),
);

void main() {
  testWidgets(
    'a playback ticker follows Flutter frame time and stops on disposal',
    (tester) async {
      final ticks = <Duration>[];
      await tester.pumpWidget(host(_Clock(ticks)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Toggle'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(ticks, [Duration.zero, const Duration(milliseconds: 500)]);
      // Check the frame that received the tick, before any tap or extra pump.
      final slider = find.byType(Slider);
      expect(tester.widget<Slider>(slider).value, 30000);
      await tester.tap(find.text('Toggle'));
      await tester.pump(const Duration(seconds: 1));
      expect(ticks, hasLength(2));
      expect(tester.widget<Slider>(slider).value, 30000);
      tester.widget<Slider>(slider).onChanged!(5000);
      await tester.pump();
      expect(tester.widget<Slider>(slider).value, 5000);
      await tester.tap(find.text('Toggle'));
      await tester.pump();
      expect(ticks.last, Duration.zero);
      await tester.pumpWidget(const SizedBox.shrink());
      final count = ticks.length;
      await tester.pump(const Duration(seconds: 1));
      expect(ticks, hasLength(count));
    },
  );

  testWidgets('playback speed dropdown fits beside the elapsed time', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      host(
        d.Row(
          children: [
            const d.Text('0:00:30 / 0:01:00'),
            d.DropdownButton<int>(
              value: 60,
              items: [
                for (final speed in [1, 10, 60, 300])
                  d.DropdownMenuItem(value: speed, child: d.Text('$speed×')),
              ],
              onChanged: (speed) => selected = speed,
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('60×'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10×').last);
    await tester.pumpAndSettle();
    expect(selected, 10);
  });
}
