import 'package:dart_not_native/material.dart' show NativeUIAppHost;
import 'package:dart_not_native/testing.dart' show AppTester;
import 'package:dart_not_native/widgets.dart' as d;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  AppTester mount(d.Widget widget) {
    final ui = AppTester.widget(widget);
    addTearDown(ui.app.unmount);
    return ui;
  }

  const avatar = d.CircleAvatar(
    key: d.Key('avatar'),
    backgroundImage: d.NetworkImage('https://example.invalid/back.png'),
    foregroundImage: d.NetworkImage('https://example.invalid/front.png'),
    child: d.Text('A'),
  );

  test(
    'avatar paints initials between the two pictures and clips the layers',
    () {
      final ui = mount(avatar);
      final box = ui.get('avatar');
      expect(box.props['clip'], isTrue);
      expect(box.props['shape'], 'circle');
      final layers = box.children!.single.children!;
      expect(layers.first.props['src'], endsWith('back.png'));
      expect(layers[1].props['content'], 'A');
      expect(layers.last.props['src'], endsWith('front.png'));
      expect(layers.last.props['width'], 40);
    },
  );

  test('hidden rank leaves the avatar and its own key intact', () {
    final ui = mount(
      const d.Badge(isLabelVisible: false, label: d.Text('1st'), child: avatar),
    );
    expect(ui.hasText('1st'), isFalse);
    expect(ui.get('avatar').props['width'], 40);
  });

  test('legacy string badges and dots retain the existing protocol', () {
    final ui = mount(
      const d.Column(
        children: [
          d.Badge(label: 'Done', color: '#112233'),
          d.Badge(label: 'Next', outlined: true),
          d.Badge.dot(),
        ],
      ),
    );
    expect(ui.ofType('Badge').map((n) => n.props['variant']), [
      'solid',
      'outlined',
      'dot',
    ]);
    expect(ui.ofType('Badge').first.props['color'], '#112233');
  });

  test('the top trailing corner follows the reading direction', () {
    final ui = mount(
      const d.Directionality(
        textDirection: d.TextDirection.rtl,
        child: d.Badge(
          key: d.Key('rank'),
          offset: d.Offset(-2, -6),
          label: d.Text('2nd'),
          child: avatar,
        ),
      ),
    );
    expect(ui.get('rank').props['clip'], false);
    expect(ui.ofType('Positioned').single.props, {'left': -2, 'top': -6});
  });

  testWidgets('a failed foreground photo leaves initials visible', (
    tester,
  ) async {
    final app = d.hostApp(
      const d.CircleAvatar(
        foregroundImage: d.AssetImage('missing-avatar.png'),
        child: d.Text('A'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: NativeUIAppHost(app: app)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('A'), findsOneWidget);
    expect(find.byType(RawImage), findsNothing);
  });

  testWidgets('a visible rank overlays a list avatar without resizing it', (
    tester,
  ) async {
    final app = d.hostApp(
      const d.ListTile(
        leading: d.Badge(
          offset: d.Offset(2, -6),
          backgroundColor: d.Color(0xff114488),
          textColor: d.Color(0xffffffff),
          label: d.Text('1st'),
          child: d.CircleAvatar(child: d.Text('A')),
        ),
        title: d.Text('Alex'),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NativeUIAppHost(app: app)),
      ),
    );
    final rank = find.text('1st');
    final initial = find.text('A');
    expect(tester.widget<Text>(rank).style!.color, Colors.white);
    final stack = find.ancestor(of: rank, matching: find.byType(Stack)).first;
    expect(tester.getSize(stack), const Size.square(40));
    expect(tester.getCenter(rank).dy, lessThan(tester.getCenter(initial).dy));
    expect(
      tester.getCenter(rank).dx,
      greaterThan(tester.getCenter(initial).dx),
    );
  });
}
