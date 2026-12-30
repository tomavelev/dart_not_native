/// `Table`, `ReorderableListView`, `InteractiveViewer` and `CustomScrollView`
/// with its slivers. None was there, so an app using one did not compile.
library;

import 'package:dart_not_native/core.dart' show WidgetNode;
import 'package:dart_not_native/testing.dart';
import 'package:dart_not_native/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('a Table', () {
    Widget table({
      Map<int, TableColumnWidth>? widths,
      TableBorder? border,
    }) => _app(
      Table(
        columnWidths: widths,
        border: border,
        children: const [
          TableRow(children: [Text('a1'), Text('b1'), Text('c1')]),
          TableRow(children: [Text('a2'), Text('b2'), Text('c2')]),
        ],
      ),
    );

    List<WidgetNode> rows(AppTester app) => [
      for (final row in app.ofType('Row'))
        if ((row.children ?? const []).length == 3) row,
    ];

    test('shows every cell, row by row', () {
      final app = AppTester.widget(table());

      expect(app.texts, ['a1', 'b1', 'c1', 'a2', 'b2', 'c2']);
      expect(rows(app), hasLength(2));
    });

    test('columns share the width unless they state one', () {
      final app = AppTester.widget(
        table(
          widths: const {
            0: FixedColumnWidth(80),
            2: FlexColumnWidth(2),
          },
        ),
      );

      for (final row in rows(app)) {
        final cells = row.children!;
        // A stated width, then two shares - the second twice the first.
        expect(cells[0].type, isNot('Expanded'));
        expect(cells[0].props['width'], 80);
        expect(cells[1].type, 'Expanded');
        expect(cells[2].props['flex'], 2 * (cells[1].props['flex'] as num));
      }
    });

    test('an intrinsic column is as wide as its widest cell', () {
      double measured(String text) =>
          (TextPainter(text: TextSpan(text: text))..layout()).width
              .ceilToDouble();
      final app = AppTester.widget(
        _app(
          const Table(
            columnWidths: {
              0: IntrinsicColumnWidth(),
              1: MaxColumnWidth(FixedColumnWidth(40), IntrinsicColumnWidth()),
            },
            children: [
              TableRow(
                children: [
                  Text('short'),
                  SizedBox(width: 30),
                  Text('rest'),
                ],
              ),
              TableRow(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text('a longer one'),
                  ),
                  SizedBox(width: 60),
                  Text('rest'),
                ],
              ),
            ],
          ),
        ),
      );
      for (final row in rows(app)) {
        final cells = row.children!;
        expect(cells[0].props['width'], measured('a longer one') + 16);
        expect(cells[1].props['width'], 60, reason: 'the larger of 40 and 60');
        expect(cells[2].type, 'Expanded');
      }
    });

    test('an intrinsic column that cannot be measured shares the width', () {
      final app = AppTester.widget(
        _app(
          Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            children: [
              TableRow(children: [Builder(builder: (_) => const Text('a'))]),
            ],
          ),
        ),
      );
      final cells = app.ofType('Row').first.children!;
      expect(cells.single.type, 'Expanded');
    });

    test('a border draws lines between the rows and round the outside', () {
      final plain = AppTester.widget(table()).ofType('Box').length;
      final lined = AppTester.widget(
        table(border: TableBorder.all()),
      ).ofType('Box');

      expect(lined.length, greaterThan(plain));
      expect(
        lined.where((box) => box.props['borderWidth'] != null),
        isNotEmpty,
      );
    });

    test('a row can be decorated, and a cell placed in its row', () {
      final app = AppTester.widget(
        _app(
          Table(
            children: const [
              TableRow(
                decoration: BoxDecoration(color: Color(0xFFEEEEEE)),
                children: [
                  TableCell(
                    verticalAlignment: TableCellVerticalAlignment.middle,
                    child: Text('middle'),
                  ),
                  Text('top'),
                ],
              ),
            ],
          ),
        ),
      );

      expect(app.texts, ['middle', 'top']);
      expect(
        app.ofType('Box').where((box) => box.props['color'] == '#eeeeee'),
        hasLength(1),
      );
    });
  });

  group('a ReorderableListView', () {
    late List<String> items;
    late List<String> heard;

    setUp(() {
      items = ['a', 'b', 'c'];
      heard = [];
    });

    Widget list() => _app(
      ReorderableListView(
        onReorderStart: (index) => heard.add('start $index'),
        onReorderEnd: (index) => heard.add('end $index'),
        onReorder: (from, to) {
          heard.add('reorder $from $to');
          // What every Flutter app writes.
          if (to > from) to--;
          items.insert(to, items.removeAt(from));
        },
        children: [
          for (final item in items) Text(item, key: ValueKey(item)),
        ],
      ),
    );

    /// The boxes that can be picked up, and those that take a drop, in order.
    List<WidgetNode> carried(AppTester app) => [
      for (final node in app.nodes)
        if (node.props['dragData'] is String) node,
    ];
    List<WidgetNode> targets(AppTester app) => [
      for (final node in app.nodes)
        if (node.props['dropEventId'] is String) node,
    ];

    Future<void> drag(AppTester app, int from, int onto) => app.emit(
      targets(app)[onto].props['dropEventId'] as String,
      {'data': carried(app)[from].props['dragData']},
    );

    test('long builder lists only mount the visible window and buffer', () {
      final app = AppTester.widget(
        _app(
          ReorderableListView.builder(
            itemCount: 600,
            onReorderItem: (_, _) {},
            itemBuilder: (_, i) => Text('Row $i', key: ValueKey('row-$i')),
          ),
        ),
      );
      expect(app.hasText('Row 0'), isTrue);
      expect(app.hasText('Row 599'), isFalse);
      expect(carried(app).length, lessThan(600));
    });

    test('a drag survives its source scrolling out of the window', () async {
      final app = AppTester.widget(
        _app(
          ReorderableListView.builder(
            itemCount: 600,
            onReorderItem: (from, to) => heard.add('move $from $to'),
            onReorderEnd: (index) => heard.add('end $index'),
            itemBuilder: (_, i) => Text('Row $i', key: ValueKey('row-$i')),
          ),
        ),
      );
      final source = carried(app).first;
      final id = source.props['dragEventId'];
      final token = source.props['dragData'];
      await app.emit('${id}_start');
      for (final offset in [10000, 20000, 60000]) {
        final list = app.ofType('LazyList').single;
        await app.emit(list.props['rangeEventId'] as String, {
          'offset': offset,
          'viewport': 600,
        });
      }
      expect(app.hasText('Row 0'), isFalse);
      expect(app.hasText('Row 599'), isTrue);
      final target = targets(app).last.props['dropEventId'] as String;
      await app.emit(target, {'data': token});
      await app.emit('${id}_end');
      expect(heard, ['move 0 599', 'end 0']);
      // The unmounted source must no longer accept a stale drop.
      await app.emit(target, {'data': token});
      expect(heard, ['move 0 599', 'end 0']);
    });

    test('removing a row during a drag invalidates its indices', () async {
      final count = ValueNotifier(3);
      final app = AppTester.widget(
        _app(
          ValueListenableBuilder<int>(
            valueListenable: count,
            builder: (_, length, _) => ReorderableListView.builder(
              itemCount: length,
              onReorderItem: (from, to) => heard.add('move $from $to'),
              itemBuilder: (_, i) => Text('Row $i', key: ValueKey('row-$i')),
            ),
          ),
        ),
      );
      final source = carried(app).last;
      final id = source.props['dragEventId'];
      await app.emit('${id}_start');
      count.value = 2;
      expect(targets(app), hasLength(2));
      await app.emit(targets(app).first.props['dropEventId'] as String, {
        'data': source.props['dragData'],
      });
      await app.emit('${id}_end');
      expect(heard, isEmpty);
    });

    test('only an enabled custom handle starts a drag', () async {
      final app = AppTester.widget(
        _app(
          ReorderableListView.builder(
            buildDefaultDragHandles: false,
            itemCount: items.length,
            onReorderItem: (from, to) => items.insert(to, items.removeAt(from)),
            itemBuilder: (_, i) => Row(
              key: ValueKey(items[i]),
              children: [
                Text(items[i]),
                if (i != 1)
                  ReorderableDragStartListener(
                    index: i,
                    enabled: i == 0,
                    child: const Text('Drag'),
                  ),
              ],
            ),
          ),
        ),
      );
      expect(carried(app), hasLength(1));
      expect(targets(app), hasLength(3));
      await drag(app, 0, 2);
      expect(items, ['b', 'c', 'a']);
    });

    test('without default or custom handles no row starts a drag', () {
      final app = AppTester.widget(
        _app(
          ReorderableListView(
            buildDefaultDragHandles: false,
            onReorderItem: (_, _) => fail('read-only list reordered'),
            children: [
              for (final item in items) Text(item, key: ValueKey(item)),
            ],
          ),
        ),
      );
      expect(carried(app), isEmpty);
    });

    test('a drop from a different list cannot reorder local rows', () async {
      final app = AppTester.widget(
        _app(
          Column(
            children: [
              for (final count in [3, 1])
                ReorderableListView.builder(
                  shrinkWrap: true,
                  itemCount: count,
                  itemBuilder: (_, i) =>
                      Text('row $i', key: ValueKey('$count-$i')),
                  onReorderItem: (from, to) => heard.add('$from $to'),
                ),
            ],
          ),
        ),
      );
      addTearDown(app.app.unmount);
      await drag(app, 2, 3);
      expect(heard, isEmpty);
      await drag(app, 2, 0);
      expect(heard, ['2 0']);
    });

    test('a builder supplies the key and child in one call per row', () {
      var builds = 0;
      final app = AppTester.widget(
        _app(
          ReorderableListView.builder(
            itemCount: 3,
            itemBuilder: (_, i) => Text('row $i', key: ValueKey(builds++)),
            onReorderItem: (_, _) {},
          ),
        ),
      );
      addTearDown(app.app.unmount);
      expect(builds, 3);
    });

    test('every row can be picked up, and takes a drop', () {
      final app = AppTester.widget(list());

      expect(app.texts, ['a', 'b', 'c']);
      expect(carried(app), hasLength(3));
      expect(targets(app), hasLength(3));
    });

    test('onReorderItem receives the final index when moving down', () async {
      final app = AppTester.widget(
        _app(
          ReorderableListView.builder(
            itemCount: items.length,
            itemBuilder: (_, i) => Text(items[i], key: ValueKey(items[i])),
            onReorderItem: (from, to) => items.insert(to, items.removeAt(from)),
          ),
        ),
      );
      await drag(app, 0, 2);
      expect(items, ['b', 'c', 'a']);
    });

    test('onReorderItem receives the final index when moving up', () async {
      final app = AppTester.widget(
        _app(
          ReorderableListView(
            onReorderItem: (from, to) => items.insert(to, items.removeAt(from)),
            children: [
              for (final item in items) Text(item, key: ValueKey(item)),
            ],
          ),
        ),
      );
      await drag(app, 2, 0);
      expect(items, ['c', 'a', 'b']);
    });

    test('requires exactly one reorder callback', () {
      expect(
        () => ReorderableListView(children: const []),
        throwsAssertionError,
      );
      expect(
        () => ReorderableListView.builder(
          itemCount: 0,
          itemBuilder: (_, _) => const Text('unused'),
          onReorder: (_, _) {},
          onReorderItem: (_, _) {},
        ),
        throwsAssertionError,
      );
    });

    test('dropped on a later row, it goes after it', () async {
      final app = AppTester.widget(list());

      await drag(app, 0, 2);

      expect(heard, ['reorder 0 3']);
      expect(items, ['b', 'c', 'a']);
    });

    test('dropped on an earlier row, it goes before it', () async {
      final app = AppTester.widget(list());

      await drag(app, 2, 0);

      expect(heard, ['reorder 2 0']);
      expect(items, ['c', 'a', 'b']);
    });

    test('dropped on itself, nothing moves', () async {
      final app = AppTester.widget(list());

      await drag(app, 1, 1);

      expect(heard, isEmpty);
    });

    test('the app is told when a drag starts and ends', () async {
      final app = AppTester.widget(list());
      final id = carried(app)[1].props['dragEventId'] as String;

      await app.emit('${id}_start');
      await app.emit('${id}_end');

      expect(heard, ['start 1', 'end 1']);
    });

    group('while a row is over another', () {
      /// The heights of the gaps round each row, in order: before a, after
      /// a, before b, and so on.
      List<num> gaps(AppTester app) => [
        for (final column in app.ofType('Column'))
          if ((column.children ?? const []).length == 3 &&
              column.children!.first.props.containsKey('animateMs'))
            for (final i in const [0, 2])
              (column.children![i].props['height'] as num?) ?? 0,
      ];

      Future<void> hover(AppTester app, int from, int over) async {
        final id = carried(app)[from].props['dragEventId'] as String;
        await app.emit('${id}_start');
        await app.emit(
          '${targets(app)[over].props['dropEventId']}_hover',
          {'over': true},
        );
      }

      Future<void> measure(AppTester app, double height) async {
        for (final node in app.nodes.toList()) {
          final id = node.props['sizeEventId'];
          if (id is String) {
            await app.emit(id, {'width': 300.0, 'height': height});
          }
        }
      }

      test('at rest the rows do not part', () {
        final app = AppTester.widget(list());
        expect(gaps(app), everyElement(0));
      });

      test('coming from above, a gap opens after it', () async {
        final app = AppTester.widget(list());
        await measure(app, 56);
        await hover(app, 0, 2);

        expect(gaps(app), [0, 0, 0, 0, 0, 56]);
      });

      test('coming from below, before it', () async {
        final app = AppTester.widget(list());
        await measure(app, 64);
        await hover(app, 2, 1);

        expect(gaps(app), [0, 0, 64, 0, 0, 0]);
      });

      test('and the gap closes when it moves on', () async {
        final app = AppTester.widget(list());
        await hover(app, 0, 1);
        await app.emit(
          '${targets(app)[1].props['dropEventId']}_hover',
          {'over': false},
        );

        expect(gaps(app), everyElement(0));
      });
    });

    test('the builder form builds the same rows', () {
      final app = AppTester.widget(
        _app(
          ReorderableListView.builder(
            itemCount: 2,
            onReorder: (_, _) {},
            itemBuilder: (context, index) =>
                Text('row $index', key: ValueKey(index)),
          ),
        ),
      );

      expect(app.texts, ['row 0', 'row 1']);
    });
  });

  group('an InteractiveViewer', () {
    Map<String, dynamic>? moved(AppTester app) {
      for (final node in app.nodes) {
        final transform = node.props['transform'];
        if (transform is Map) return Map<String, dynamic>.from(transform);
      }
      return null;
    }

    test('at rest it is its child, in a box that hears a pan', () {
      final app = AppTester.widget(
        _app(const InteractiveViewer(child: Text('Map'))),
      );

      expect(app.hasText('Map'), isTrue);
      expect(moved(app), {'scale': 1.0});
      expect(app.nodes.any((n) => n.props['panEventId'] is String), isTrue);
    });

    test('a finger pans the child', () async {
      final app = AppTester.widget(
        _app(const InteractiveViewer(child: Text('Map'))),
      );
      final pan = app.nodes
          .firstWhere((n) => n.props['panEventId'] is String)
          .props['panEventId'] as String;

      await app.emit('${pan}_start', const {});
      await app.emit('${pan}_update', {'dx': 30.0, 'dy': -10.0});
      await app.emit('${pan}_update', {'dx': 5.0, 'dy': 0.0});

      expect(moved(app)!['dx'], 35);
      expect(moved(app)!['dy'], -10);
    });

    test('the controller zooms it, within the scales it allows', () async {
      final controller = TransformationController();
      final app = AppTester.widget(
        _app(
          InteractiveViewer(
            transformationController: controller,
            maxScale: 3,
            child: const Text('Map'),
          ),
        ),
      );

      controller.value = Matrix4.identity()..scale(2.0);
      await Future<void>.delayed(Duration.zero);
      expect(moved(app)!['scale'], 2);

      controller.value = Matrix4.identity()..scale(10.0);
      await Future<void>.delayed(Duration.zero);
      expect(moved(app)!['scale'], 3);
    });

    test('with panning and scaling off there is nothing to hear', () {
      final app = AppTester.widget(
        _app(
          const InteractiveViewer(
            panEnabled: false,
            scaleEnabled: false,
            child: Text('Map'),
          ),
        ),
      );

      expect(app.nodes.any((n) => n.props['panEventId'] is String), isFalse);
    });

    group('two fingers', () {
      /// A viewer 200 by 100, measured, and the pan it hears on.
      Future<(AppTester, String)> viewer({
        bool panEnabled = true,
        double maxScale = 2.5,
      }) async {
        final app = AppTester.widget(
          _app(
            InteractiveViewer(
              panEnabled: panEnabled,
              maxScale: maxScale,
              child: const Text('Map'),
            ),
          ),
        );
        for (final node in app.nodes.toList()) {
          final id = node.props['sizeEventId'];
          if (id is String) {
            await app.emit(id, {'width': 200.0, 'height': 100.0});
          }
        }
        final pan = app.nodes.firstWhere((n) => n.props['panEventId'] is String);
        expect(pan.props['panScale'], isTrue);
        return (app, pan.props['panEventId'] as String);
      }

      test('spread, zoom it about the point between them', () async {
        final (app, pan) = await viewer();
        await app.emit('${pan}_start', {'x': 50.0, 'y': 25.0});
        await app.emit('${pan}_update', {
          'x': 50.0,
          'y': 25.0,
          'scale': 2.0,
          'pointers': 2,
        });

        // The middle is (100, 50): twice as big about (50, 25), the point
        // under the fingers stays where it was.
        expect(moved(app), {'scale': 2.0, 'dx': 50.0, 'dy': 25.0});
      });

      test('no further than it allows', () async {
        final (app, pan) = await viewer(maxScale: 1.5);
        await app.emit('${pan}_start', {'x': 100.0, 'y': 50.0});
        await app.emit('${pan}_update', {
          'x': 100.0,
          'y': 50.0,
          'scale': 4.0,
          'pointers': 2,
        });

        expect(moved(app)!['scale'], 1.5);
      });

      test('with panning off they still zoom, and do not pan', () async {
        final (app, pan) = await viewer(panEnabled: false);
        await app.emit('${pan}_start', {'x': 100.0, 'y': 50.0});
        await app.emit('${pan}_update', {
          'x': 100.0,
          'y': 50.0,
          'dx': 20.0,
          'scale': 1.5,
          'pointers': 2,
        });

        expect(moved(app), {'scale': 1.5});
      });
    });

    test('a pan along one axis says which', () {
      final app = AppTester.widget(
        _app(
          const InteractiveViewer(
            panAxis: PanAxis.horizontal,
            child: Text('Map'),
          ),
        ),
      );

      expect(
        app.nodes.firstWhere((n) => n.props['panEventId'] is String)
            .props['panAxis'],
        'horizontal',
      );
    });
  });

  group('a CustomScrollView', () {
    test('a header pinned further down sticks once scrolled past', () {
      final app = AppTester.widget(
        _app(
          CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(child: Text('Intro')),
              SliverPersistentHeader(
                pinned: true,
                delegate: _TitleHeader('Section'),
              ),
              const SliverToBoxAdapter(child: Text('Body')),
            ],
          ),
        ),
      );
      final sticky = app.nodes.where((n) => n.props['sticky'] == true);
      expect(sticky, hasLength(1));
      bool holds(WidgetNode n, String text) =>
          (n.type == 'Text' && n.props['content'] == text) ||
          (n.children ?? const <WidgetNode>[]).any((c) => holds(c, text));
      expect(holds(sticky.single, 'Section'), isTrue);
      expect(app.texts, ['Intro', 'Section', 'Body']);
    });

    test('one not pinned does not', () {
      final app = AppTester.widget(
        _app(
          CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(child: Text('Intro')),
              SliverPersistentHeader(delegate: _TitleHeader('Section')),
            ],
          ),
        ),
      );
      expect(app.nodes.any((n) => n.props['sticky'] == true), isFalse);
    });

    test('a bar\'s title is at the start of the line, either way', () {
      List<Object?> titleAlignment(TextDirection reading) {
        final app = AppTester.widget(
          _app(
            Directionality(
              textDirection: reading,
              child: const CustomScrollView(
                slivers: [SliverAppBar(pinned: true, title: Text('Bar'))],
              ),
            ),
          ),
        );
        bool holdsTitle(WidgetNode node) =>
            (node.type == 'Text' && node.props['content'] == 'Bar') ||
            (node.children ?? const <WidgetNode>[]).any(holdsTitle);
        final aligned = app.nodes.lastWhere(
          (n) => n.props['alignment'] is List && holdsTitle(n),
        );
        return aligned.props['alignment'] as List;
      }

      expect(titleAlignment(TextDirection.ltr).first, -1);
      expect(titleAlignment(TextDirection.rtl).first, 1);
    });

    test('is one scroller, with every sliver\'s boxes in order', () {
      final app = AppTester.widget(
        _app(
          CustomScrollView(
            slivers: [
              const SliverAppBar(title: Text('Bar')),
              const SliverToBoxAdapter(child: Text('Intro')),
              SliverList.list(children: const [Text('one'), Text('two')]),
              SliverList.builder(
                itemCount: 2,
                itemBuilder: (context, index) => Text('built $index'),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(8),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => index < 2 ? Text('padded $index') : null,
                  ),
                ),
              ),
              const SliverFillRemaining(child: Text('The rest')),
            ],
          ),
        ),
      );

      expect(app.ofType('Scroll'), hasLength(1));
      expect(app.texts, [
        'Bar',
        'Intro',
        'one',
        'two',
        'built 0',
        'built 1',
        'padded 0',
        'padded 1',
        'The rest',
      ]);
    });

    test('separated puts something between each two', () {
      final app = AppTester.widget(
        _app(
          CustomScrollView(
            slivers: [
              SliverList.separated(
                itemCount: 3,
                itemBuilder: (context, index) => Text('item $index'),
                separatorBuilder: (context, index) => Text('gap $index'),
              ),
            ],
          ),
        ),
      );

      expect(app.texts, ['item 0', 'gap 0', 'item 1', 'gap 1', 'item 2']);
    });

    test('a grid among the slivers is a grid that does not scroll itself', () {
      final app = AppTester.widget(
        _app(
          CustomScrollView(
            slivers: [
              SliverGrid.count(
                crossAxisCount: 2,
                children: const [Text('g0'), Text('g1'), Text('g2')],
              ),
            ],
          ),
        ),
      );

      expect(app.texts, ['g0', 'g1', 'g2']);
      // The view's scroller, and no second one for the grid.
      expect(app.ofType('Scroll'), hasLength(1));
      expect(app.ofType('GridView'), hasLength(1));
    });

    test('a sliver that is hidden gives its replacement instead', () {
      final app = AppTester.widget(
        _app(
          const CustomScrollView(
            slivers: [
              SliverVisibility(
                visible: false,
                sliver: SliverToBoxAdapter(child: Text('Hidden')),
                replacementSliver: SliverToBoxAdapter(child: Text('Instead')),
              ),
            ],
          ),
        ),
      );

      expect(app.texts, ['Instead']);
    });

    test('a persistent header is drawn at its full height', () {
      final app = AppTester.widget(
        _app(
          CustomScrollView(
            slivers: [SliverPersistentHeader(delegate: _Header(), pinned: true)],
          ),
        ),
      );

      expect(app.hasText('Header at 0.0'), isTrue);
      expect(
        app.nodes.any((node) => node.props['height'] == 120),
        isTrue,
      );
    });

    test('an app bar with flexible space shows both titles\' places', () {
      final app = AppTester.widget(
        _app(
          const CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 160,
                actions: [Text('Action')],
                flexibleSpace: FlexibleSpaceBar(title: Text('Tall title')),
              ),
            ],
          ),
        ),
      );

      expect(app.texts, containsAll(['Tall title', 'Action']));
      expect(app.nodes.any((node) => node.props['height'] == 160), isTrue);
    });

    group('pinned at the top', () {
      bool scrolls(AppTester app, String text) => app
          .ofType('Scroll')
          .any((scroll) => _texts(scroll).contains(text));

      test('an app bar stands above the scroller, not in it', () {
        final app = AppTester.widget(
          _app(
            const CustomScrollView(
              slivers: [
                SliverAppBar(title: Text('Bar'), pinned: true),
                SliverToBoxAdapter(child: Text('Row')),
              ],
            ),
          ),
        );

        expect(app.hasText('Bar'), isTrue);
        expect(scrolls(app, 'Bar'), isFalse);
        expect(scrolls(app, 'Row'), isTrue);
      });

      test('one that is not pinned scrolls with the rest', () {
        final app = AppTester.widget(
          _app(
            const CustomScrollView(
              slivers: [
                SliverAppBar(title: Text('Bar')),
                SliverToBoxAdapter(child: Text('Row')),
              ],
            ),
          ),
        );

        expect(scrolls(app, 'Bar'), isTrue);
      });

      test('a tall one collapses over the content as it scrolls', () async {
        final app = AppTester.widget(
          _app(
            const CustomScrollView(
              slivers: [
                SliverAppBar(
                  title: Text('Bar'),
                  pinned: true,
                  expandedHeight: 160,
                  flexibleSpace: FlexibleSpaceBar(title: Text('Tall title')),
                ),
                SliverToBoxAdapter(child: Text('Row')),
              ],
            ),
          ),
        );

        expect(scrolls(app, 'Bar'), isFalse);
        expect(scrolls(app, 'Tall title'), isFalse);
        expect(scrolls(app, 'Row'), isTrue);
        // The content starts below the bar at its full height.
        final scroll = app.ofType('Scroll').single;
        expect(
          _nodes(scroll).any((node) => node.props['height'] == 160),
          isTrue,
        );
        bool tall(double height) => app.nodes.any(
          (node) =>
              node.props['height'] == height &&
              !_nodes(scroll).contains(node),
        );
        expect(tall(160), isTrue);

        await app.emit(scroll.props['scrollEventId'] as String, {
          'offset': 50.0,
          'maxExtent': 600.0,
          'viewport': 600.0,
        });
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(tall(110), isTrue);
        // And it follows the scroller each frame, down to the toolbar.
        final link = app.nodes
            .map((node) => node.props['scrollLink'])
            .whereType<Map>()
            .firstWhere((link) => link.containsKey('height'));
        final heights = (link['height'] as List).cast<double>();
        expect(heights.first, 160);
        expect(heights.last, 56);
      });

      test('a floating one floats over the content', () async {
        final app = AppTester.widget(
          _app(
            const CustomScrollView(
              slivers: [
                SliverAppBar(title: Text('Bar'), floating: true, snap: true),
                SliverToBoxAdapter(child: Text('Row')),
              ],
            ),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(scrolls(app, 'Bar'), isFalse);
        final float = app.nodes
            .map((n) => n.props['scrollFloat'])
            .whereType<Map>()
            .single;
        expect(float['extent'], 56);
        expect(float['snap'], isTrue);
        final scroll = app.ofType('Scroll').single;
        expect(scroll.props['scrollLinkSource'], float['source']);
      });

      test('a header pinned straight after a pinned bar is held too', () {
        final app = AppTester.widget(
          _app(
            CustomScrollView(
              slivers: [
                const SliverAppBar(title: Text('Bar'), pinned: true),
                SliverPersistentHeader(delegate: _Header(), pinned: true),
                const SliverToBoxAdapter(child: Text('Row')),
              ],
            ),
          ),
        );

        expect(scrolls(app, 'Header at 0.0'), isFalse);
        expect(scrolls(app, 'Row'), isTrue);
      });

      test('a header pinned further down scrolls away', () {
        final app = AppTester.widget(
          _app(
            CustomScrollView(
              slivers: [
                const SliverToBoxAdapter(child: Text('Row')),
                SliverPersistentHeader(delegate: _Header(), pinned: true),
              ],
            ),
          ),
        );

        expect(scrolls(app, 'Header at 0.0'), isTrue);
      });

      test('a view that takes only the room it needs holds nothing', () {
        final app = AppTester.widget(
          _app(
            const CustomScrollView(
              shrinkWrap: true,
              slivers: [
                SliverAppBar(title: Text('Bar'), pinned: true),
                SliverToBoxAdapter(child: Text('Row')),
              ],
            ),
          ),
        );

        expect(scrolls(app, 'Bar'), isTrue);
      });
    });

    test('a RefreshIndicator over one refreshes it', () {
      final app = AppTester.widget(
        _app(
          RefreshIndicator(
            onRefresh: () async {},
            child: const CustomScrollView(
              slivers: [SliverToBoxAdapter(child: Text('Row'))],
            ),
          ),
        ),
      );

      expect(
        app.ofType('Scroll').single.props['refreshEventId'],
        isA<String>(),
      );
    });
  });
}

class _Header extends SliverPersistentHeaderDelegate {
  @override
  double get minExtent => 60;
  @override
  double get maxExtent => 120;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => Text('Header at $shrinkOffset');
  @override
  bool shouldRebuild(_Header oldDelegate) => false;
}

Iterable<WidgetNode> _nodes(WidgetNode node) sync* {
  yield node;
  for (final child in node.children ?? const <WidgetNode>[]) {
    yield* _nodes(child);
  }
}

List<String> _texts(WidgetNode node) => [
  for (final inner in _nodes(node))
    if (inner.props['content'] case final String text) text,
];

class _TitleHeader extends SliverPersistentHeaderDelegate {
  _TitleHeader(this.title);
  final String title;
  @override
  double get minExtent => 40;
  @override
  double get maxExtent => 40;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      Text(title);
  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate old) => false;
}
