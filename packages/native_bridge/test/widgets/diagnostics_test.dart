import 'package:dart_not_native/testing.dart';
import 'package:dart_not_native/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final warnings = <String>[];
  setUp(() {
    warnings.clear();
    WidgetDiagnostics.onUnsupportedProperty = warnings.add;
  });
  tearDown(() => WidgetDiagnostics.onUnsupportedProperty = null);
  void mount(Widget widget) {
    final app = AppTester.widget(widget);
    addTearDown(app.app.unmount);
  }

  test('default and supported properties stay quiet', () {
    mount(
      const MaterialApp(
        title: 'App',
        color: Color(0xff001122),
        home: TextField(cursorColor: Color(0xff001122)),
      ),
    );
    mount(const TextField(autocorrect: false, enableSuggestions: false));
    mount(TextFormField(autocorrect: false, enableSuggestions: false));
    expect(warnings, isEmpty);
  });

  test('warns once per property per host without recording values', () {
    const screen = MaterialApp(
      title: 'private value',
      debugShowCheckedModeBanner: false,
      home: Column(
        children: [TextField(cursorWidth: 4), TextField(cursorWidth: 6)],
      ),
    );
    mount(screen);
    expect(warnings, hasLength(2));
    expect(warnings.join(), contains('TextField.cursorWidth'));
    expect(warnings.join(), contains('MaterialApp.debugShowCheckedModeBanner'));
    expect(warnings.join(), isNot(contains('private value')));
    mount(screen);
    expect(warnings, hasLength(4));
  });

  test('fields and pages identify the original widget', () {
    mount(TextFormField(cursorWidth: 3));
    mount(const PageView(pageSnapping: false, children: [Text('Page')]));
    expect(warnings, hasLength(2));
    expect(warnings.first, contains('TextFormField.cursorWidth'));
    expect(warnings.last, contains('PageView.pageSnapping'));
  });

  test('a disabled listener is silent', () {
    WidgetDiagnostics.onUnsupportedProperty = null;
    mount(const TextField(showCursor: false));
    expect(warnings, isEmpty);
  });
}
