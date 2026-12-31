import 'package:dart_not_native/testing.dart';
import 'package:dart_not_native/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Router extends RouterConfig {
  @override
  Widget build(BuildContext context) => const Text('Route');
}

void main() {
  test('validation keeps an explicitly undecorated field unstyled', () {
    final error = ValueNotifier<String?>(null);
    addTearDown(error.dispose);
    final ui = AppTester.widget(
      MaterialApp(
        theme: ThemeData(
          inputDecorationTheme: const InputDecorationTheme(
            border: OutlineInputBorder(),
            filled: true,
            contentPadding: EdgeInsets.all(12),
          ),
        ),
        home: ValueListenableBuilder<String?>(
          valueListenable: error,
          builder: (_, message, _) =>
              TextFormField(decoration: null, forceErrorText: message),
        ),
      ),
    );
    addTearDown(ui.app.unmount);
    for (final message in [null, 'Required', null]) {
      error.value = message;
      final props = ui.ofType('TextField').single.props;
      expect(props['error'], message);
      for (final name in ['border', 'fillColor', 'contentPadding']) {
        expect(props.containsKey(name), isFalse, reason: name);
      }
    }
  });


  test(
    'a generated title sees the resolved locale and overrides the literal',
    () {
      final locale = ValueNotifier(const Locale('en'));
      addTearDown(locale.dispose);
      final ui = AppTester.widget(
        ValueListenableBuilder<Locale>(
          valueListenable: locale,
          builder: (_, value, _) => MaterialApp.router(
            routerConfig: _Router(),
            title: 'Fallback',
            color: const Color(0xff112233),
            locale: value,
            supportedLocales: const [Locale('en'), Locale('fr')],
            onGenerateTitle: (context) =>
                Localizations.localeOf(context).languageCode == 'fr'
                ? 'Voyages'
                : 'Trips',
            builder: (_, _) => const Text('Custom shell'),
          ),
        ),
      );
      addTearDown(ui.app.unmount);
      expect(ui.app.applicationTitle.value, (
        title: 'Trips',
        color: 0xff112233,
      ));
      locale.value = const Locale('fr');
      expect(ui.app.applicationTitle.value?.title, 'Voyages');
    },
  );

  test(
    'theme defaults reach plain and form fields and respect local values',
    () {
      final themed = ThemeData(
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Color(0xff123456), width: 3),
          ),
          filled: true,
          fillColor: Color(0xffabcdef),
        ),
      );
      final ui = AppTester.widget(
        MaterialApp(
          theme: themed.copyWith(primaryColor: const Color(0xff654321)),
          home: Column(
            children: [
              const TextField(),
              TextFormField(
                decoration: const InputDecoration(
                  border: UnderlineInputBorder(),
                  filled: false,
                ),
              ),
              const TextField(decoration: null),
              TextFormField(decoration: null),
              Theme(
                data: ThemeData(
                  inputDecorationTheme: const InputDecorationTheme(
                    border: InputBorder.none,
                  ),
                ),
                child: const TextField(),
              ),
            ],
          ),
        ),
      );
      addTearDown(ui.app.unmount);
      final fields = ui.ofType('TextField').map((node) => node.props).toList();
      expect(fields[0]['border'], 'outline');
      expect(fields[0]['fillColor'], '#abcdef');
      expect(fields[1]['border'], 'underline');
      expect(fields[1]['focusedBorderColor'], '#123456');
      expect(fields[1].containsKey('fillColor'), isFalse);
      expect(fields[2].containsKey('border'), isFalse);
      expect(fields[3].containsKey('border'), isFalse);
      expect(fields[4]['border'], 'none');
      expect(fields[4].containsKey('fillColor'), isFalse);
    },
  );
}
