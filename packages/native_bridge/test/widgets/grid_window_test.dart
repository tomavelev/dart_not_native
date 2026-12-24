import 'package:dart_not_native/testing.dart';
import 'package:dart_not_native/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const fixed = SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 3,
    mainAxisExtent: 50,
    crossAxisSpacing: 4,
  );
  Widget cell(BuildContext _, int i) => Text('cell $i');

  test(
    'vertical builder moves the window by row and stops at itemCount',
    () async {
      final app = AppTester.widget(
        GridView.builder(
          key: const ValueKey('gallery'),
          gridDelegate: fixed,
          itemCount: 10000,
          itemBuilder: cell,
        ),
      );
      final list = app.ofType('LazyList').single;
      expect(list.props['id'], 'gallery');
      expect(list.props['itemCount'], 3334);
      expect(list.props['itemExtent'], 50);
      expect(app.ofType('Text').length, lessThan(120));
      expect(app.hasText('cell 0'), isTrue);
      await app.emit(list.props['rangeEventId'] as String, {
        'first': 3330,
        'last': 3333,
      });
      expect(app.hasText('cell 0'), isFalse);
      expect(app.hasText('cell 9999'), isTrue);
      expect(app.hasText('cell 10000'), isFalse);
      expect(app.ofType('GridView').last.children, hasLength(1));
    },
  );

  test(
    'measured width changes column count and excludes the final gap',
    () async {
      final app = AppTester.widget(
        GridView.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 100,
            mainAxisSpacing: 5,
            mainAxisExtent: 40,
          ),
          padding: const EdgeInsets.all(10),
          itemCount: 101,
          itemBuilder: cell,
        ),
      );
      final box = app.nodes.firstWhere((n) => n.props['sizeEventId'] != null);
      await app.emit(box.props['sizeEventId'] as String, {
        'width': 320,
        'height': 200,
      });
      final list = app.ofType('LazyList').single;
      expect(list.props['itemCount'], 34);
      expect(list.props['totalExtent'], 34 * 45 - 5);
      expect(list.props['padding'], [10, 10, 10, 10]);
      await app.emit(list.props['rangeEventId'] as String, {
        'offset': 1350,
        'viewport': 200,
      });
      expect(app.hasText('cell 100'), isTrue);
      expect(app.hasText('cell 0'), isFalse);
    },
  );

  test('horizontal columns move on a scroll report and on jumpTo', () async {
    final controller = ScrollController();
    final app = AppTester.widget(
      GridView.builder(
        controller: controller,
        scrollDirection: Axis.horizontal,
        gridDelegate: fixed,
        itemCount: 10000,
        itemBuilder: cell,
      ),
    );
    final scroll = app.ofType('Scroll').single;
    expect(scroll.props['axis'], 'horizontal');
    expect(app.ofType('Text').length, lessThan(180));
    await app.emit(scroll.props['scrollEventId'] as String, {
      'offset': 50000,
      'viewport': 300,
      'maxExtent': 166400,
    });
    expect(controller.offset, 50000);
    expect(app.hasText('cell 3000'), isTrue);
    expect(app.hasText('cell 0'), isFalse);
    controller.jumpTo(0);
    await Future<void>.delayed(Duration.zero);
    expect(app.hasText('cell 0'), isTrue);
    expect(app.hasText('cell 3000'), isFalse);
  });

  test('a shrink-wrapped builder keeps every row', () {
    final app = AppTester.widget(
      GridView.builder(
        shrinkWrap: true,
        gridDelegate: fixed,
        itemCount: 101,
        itemBuilder: cell,
      ),
    );
    expect(app.ofType('LazyList'), isEmpty);
    expect(app.hasText('cell 100'), isTrue);
  });

  test('horizontal builder without a count stops on null', () {
    final app = AppTester.widget(
      GridView.builder(
        scrollDirection: Axis.horizontal,
        gridDelegate: fixed,
        itemBuilder: (context, index) =>
            index < 5 ? cell(context, index) : null,
      ),
    );
    expect(app.ofType('Text'), hasLength(5));
    expect(app.ofType('Column').last.children, hasLength(2));
  });
}
