import 'package:dart_not_native/testing.dart';
import 'package:dart_not_native/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('banner scopes its content style and dispatches its action', () async {
    var taps = 0;
    final app = AppTester.widget(
      MaterialBanner(
        content: const Text('Notice'),
        contentTextStyle: const TextStyle(
          color: Color(0xff112233),
          fontSize: 19,
        ),
        actions: [
          TextButton(
            key: const ValueKey('save'),
            onPressed: () => taps++,
            child: const Text('Save'),
          ),
        ],
      ),
    );
    addTearDown(app.app.unmount);
    final text = app.ofType('Text').first;
    expect(text.props['fontSize'], 19);
    expect(text.props['color'], '#112233');
    expect(app.ofType('Divider'), hasLength(1));
    await app.tap('save');
    expect(taps, 1);
  });

  test('raised banners omit the divider and resolve directional padding', () {
    final app = AppTester.widget(
      const Directionality(
        textDirection: TextDirection.rtl,
        child: MaterialBanner(
          elevation: 3,
          leading: Icon(Icons.info),
          leadingPadding: EdgeInsetsDirectional.only(end: 11),
          padding: EdgeInsetsDirectional.only(start: 19),
          content: Text('Notice'),
          actions: [Text('Close')],
        ),
      ),
    );
    addTearDown(app.app.unmount);
    expect(app.ofType('Divider'), isEmpty);
    final padding = app.ofType('Padding');
    expect(padding.map((n) => n.props['paddingRight']), contains(19));
    expect(padding.map((n) => n.props['paddingLeft']), contains(11));
  });
}
