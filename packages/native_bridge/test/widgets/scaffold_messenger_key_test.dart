import 'package:dart_not_native/testing.dart';
import 'package:dart_not_native/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Router extends RouterConfig {
  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('Route'));
}

void main() {
  test(
    'changing messenger keys preserves a pushed page and its state',
    () async {
      final first = GlobalKey<ScaffoldMessengerState>();
      final second = GlobalKey<ScaffoldMessengerState>();
      final key = ValueNotifier<GlobalKey<ScaffoldMessengerState>?>(first);
      addTearDown(key.dispose);
      late BuildContext home;
      late StateSetter pageState;
      late ScaffoldMessengerState messenger;
      final ui = AppTester.widget(
        ValueListenableBuilder<GlobalKey<ScaffoldMessengerState>?>(
          valueListenable: key,
          builder: (_, value, _) => MaterialApp(
            scaffoldMessengerKey: value,
            home: Builder(
              builder: (context) {
                home = context;
                return const Text('Home');
              },
            ),
          ),
        ),
      );
      addTearDown(ui.app.unmount);
      final navigator = Navigator.of(home);
      navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => StatefulBuilder(
            builder: (context, setState) {
              pageState = setState;
              messenger = ScaffoldMessenger.of(context);
              return const Text('Details');
            },
          ),
        ),
      );
      await pumpEventQueue();
      expect(ui.hasText('Details'), isTrue);
      final original = pageState;
      key.value = second;
      expect(ui.hasText('Details'), isTrue);
      expect(pageState, equals(original));
      expect(messenger, same(second.currentState));
      key.value = null;
      expect(ui.hasText('Details'), isTrue);
      expect(pageState, equals(original));
      key.value = first;
      expect(messenger, same(first.currentState));
      expect(pageState, equals(original));
      navigator.pop();
      await pumpEventQueue();
      expect(ui.hasText('Home'), isTrue);
    },
  );

  test('a service can replace a snackbar without a page context', () async {
    final key = GlobalKey<ScaffoldMessengerState>();
    final warnings = <String>[];
    WidgetDiagnostics.onUnsupportedProperty = warnings.add;
    addTearDown(() => WidgetDiagnostics.onUnsupportedProperty = null);
    late ScaffoldMessengerState inBuilder;
    final ui = AppTester.widget(
      MaterialApp.router(
        routerConfig: _Router(),
        scaffoldMessengerKey: key,
        builder: (context, child) {
          inBuilder = ScaffoldMessenger.of(context);
          return child!;
        },
      ),
    );
    addTearDown(ui.app.unmount);
    expect(warnings, isEmpty);
    expect(key.currentState, same(inBuilder));
    expect(ui.hasText('Route'), isTrue);
    final first = key.currentState!.showSnackBar(
      const SnackBar(content: Text('Connected')),
    );
    expect(ui.ofType('Snackbar').single.props['message'], 'Connected');
    key.currentState!
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Disconnected')));
    expect(await first.closed, SnackBarClosedReason.hide);
    expect(ui.ofType('Snackbar').single.props['message'], 'Disconnected');
    expect(key.currentState, same(inBuilder));
  });

  test(
    'a messenger key follows the mounted app and shares the page queue',
    () async {
      final first = GlobalKey<ScaffoldMessengerState>();
      final second = GlobalKey<ScaffoldMessengerState>();
      final useFirst = ValueNotifier(true);
      addTearDown(useFirst.dispose);
      late ScaffoldMessengerState inPage;
      final ui = AppTester.widget(
        ValueListenableBuilder<bool>(
          valueListenable: useFirst,
          builder: (_, value, _) => MaterialApp(
            scaffoldMessengerKey: value ? first : second,
            home: Builder(
              builder: (context) {
                inPage = ScaffoldMessenger.of(context);
                return const Scaffold(body: Text('Page'));
              },
            ),
          ),
        ),
      );
      final state = first.currentState!;
      expect(state, same(inPage));
      state.showSnackBar(const SnackBar(content: Text('One')));
      inPage.showSnackBar(const SnackBar(content: Text('Two')));
      state.hideCurrentSnackBar();
      expect(ui.ofType('Snackbar').single.props['message'], 'Two');
      state.clearSnackBars();
      expect(ui.ofType('Snackbar'), isEmpty);
      useFirst.value = false;
      expect(first.currentState, isNull);
      expect(state.mounted, isFalse);
      expect(second.currentState, same(inPage));
      ui.app.unmount();
      expect(second.currentState, isNull);
    },
  );
}
