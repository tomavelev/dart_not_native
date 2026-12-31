import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const labels = ['Lent', 'Borrowed', 'Overdue', 'History'];
  late d.TabController controller;
  final taps = <int>[];

  setUp(() {
    taps.clear();
    controller = d.TabController(length: labels.length);
  });
  tearDown(() => controller.dispose());

  Future<d.TabBar> show(
    WidgetTester tester, {
    bool scrollable = false,
    double weight = 2,
    List<String> names = labels,
  }) async {
    final bar = d.TabBar(
      controller: controller,
      isScrollable: scrollable,
      indicatorWeight: weight,
      labelPadding: const d.EdgeInsets.symmetric(horizontal: 4),
      onTap: taps.add,
      tabs: [for (final label in names) d.Tab(text: label)],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: NativeUIAppHost(app: d.hostApp(bar)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return bar;
  }

  testWidgets('four fixed tabs share the available width', (tester) async {
    await show(tester);
    final bar = tester.widget<TabBar>(find.byType(TabBar));
    expect(bar.isScrollable, isFalse);
    expect(bar.labelPadding, const EdgeInsets.symmetric(horizontal: 4));
    for (final (index, label) in labels.indexed) {
      expect(
        tester.getCenter(find.text(label)).dx,
        closeTo(45 + index * 90, 1),
      );
    }
  });

  testWidgets('scrolling remains opt-in', (tester) async {
    controller.dispose();
    controller = d.TabController(length: 2);
    await show(tester, scrollable: true, names: labels.take(2).toList());
    expect(tester.widget<TabBar>(find.byType(TabBar)).isScrollable, isTrue);
  });

  testWidgets('a custom indicator contributes to the rendered height', (
    tester,
  ) async {
    final bar = await show(tester, weight: 5);
    expect(bar.preferredSize.height, 51);
    expect(
      tester.getSize(find.byType(TabBar)).height,
      bar.preferredSize.height,
    );
  });

  testWidgets('preferred height includes the indicator', (tester) async {
    final bar = await show(tester);
    expect(
      bar.preferredSize.height,
      tester.getSize(find.byType(TabBar)).height,
    );
  });

  testWidgets('controller changes update the selected tab without extra taps', (
    tester,
  ) async {
    await show(tester);
    await tester.tap(find.text('Borrowed'));
    await tester.pumpAndSettle();
    expect(controller.index, 1);
    controller.animateTo(0);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.text('Lent')),
      isSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(find.text('Borrowed')),
      isSemantics(isSelected: false),
    );
    controller.index = 3;
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.text('History')),
      isSemantics(isSelected: true),
    );
    expect(taps, [1]);
  });
}
