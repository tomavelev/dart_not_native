import 'package:dart_not_native/testing.dart';
import 'package:dart_not_native/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  AppTester mount(Widget dialog) {
    final app = AppTester.widget(dialog);
    addTearDown(app.app.unmount);
    return app;
  }

  test('dialog defaults keep the native title and unwrapped action row', () {
    final app = mount(
      const AlertDialog(
        title: Text('Heading'),
        content: Text('Body'),
        actions: [Text('OK')],
      ),
    );
    final dialog = app.ofType('Dialog').single;
    expect(dialog.props['title'], 'Heading');
    expect(dialog.children!.map((n) => n.type), ['Column', 'Row']);
    expect(dialog.children!.last.props['mainAxisAlignment'], 'end');
    expect(app.ofType('Padding'), isEmpty);
  });

  test(
    'adaptive dialog scopes styles and directional padding to each section',
    () async {
      var taps = 0;
      final warnings = <String>[];
      WidgetDiagnostics.onUnsupportedProperty = warnings.add;
      addTearDown(() => WidgetDiagnostics.onUnsupportedProperty = null);
      final app = mount(
        Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog.adaptive(
            title: const Text('Heading'),
            icon: const Icon(Icons.info),
            iconColor: const Color(0xff012345),
            contentPadding: const EdgeInsetsDirectional.only(start: 12, end: 4),
            contentTextStyle: const TextStyle(
              color: Color(0xff112233),
              fontSize: 19,
            ),
            content: const Column(
              children: [
                Text('Body'),
                Text('Override', style: TextStyle(color: Color(0xff334455))),
              ],
            ),
            actionsPadding: const EdgeInsetsDirectional.only(
              start: 6,
              bottom: 3,
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              TextButton(
                key: const ValueKey('confirm'),
                onPressed: () => taps++,
                child: const Text('OK'),
              ),
            ],
          ),
        ),
      );
      expect(warnings, isEmpty);
      final dialog = app.ofType('Dialog').single;
      expect(dialog.props['title'], 'Heading');
      final body = dialog.children!.first.children!;
      expect(body.first.props['color'], '#012345');
      expect(body.last.props['paddingLeft'], 4);
      expect(body.last.props['paddingRight'], 12);
      final texts = body.last.children!.single.children!;
      expect(texts.first.props['fontSize'], 19);
      expect(texts.first.props['color'], '#112233');
      expect(texts.last.props['color'], '#334455');
      final actions = dialog.children!.last;
      expect(actions.props['paddingRight'], 6);
      expect(actions.props['paddingBottom'], 3);
      expect(actions.children!.single.props['mainAxisAlignment'], 'center');
      expect(app.ofType('Text').last.props['color'], isNot('#112233'));
      await app.tap('confirm');
      expect(taps, 1);
    },
  );

  test('empty sections stay absent and explicit icon color wins', () {
    final warnings = <String>[];
    WidgetDiagnostics.onUnsupportedProperty = warnings.add;
    addTearDown(() => WidgetDiagnostics.onUnsupportedProperty = null);
    final app = mount(
      const AlertDialog(
        icon: Icon(Icons.info, color: Color(0xff123456)),
        iconColor: Colors.red,
        contentPadding: EdgeInsets.all(4),
        actionsPadding: EdgeInsets.all(8),
        elevation: 3,
      ),
    );
    expect(app.ofType('Icon').single.props['color'], '#123456');
    expect(app.ofType('Dialog').single.children!, hasLength(1));
    expect(app.ofType('Padding'), isEmpty);
    expect(warnings.single, contains('AlertDialog.elevation'));
  });
}
