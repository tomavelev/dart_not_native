import 'package:dart_not_native/testing.dart';
import 'package:dart_not_native/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppTester ui;
  late BuildContext page;
  setUp(() {
    ui = AppTester.widget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            page = context;
            return const Scaffold(body: Text('Home'));
          },
        ),
      ),
    );
    addTearDown(() {
      if (ui.app.isMounted) ui.app.unmount();
    });
  });

  test('popUntil stops at a named modal before reaching the page', () async {
    late BuildContext dialog;
    final answer = showDialog<String>(
      context: page,
      routeSettings: const RouteSettings(name: '/confirm'),
      builder: (context) {
        dialog = context;
        return const Text('Confirm');
      },
    );
    await pumpEventQueue();
    final route = ModalRoute.of<String>(dialog)!;
    final sheet = showModalBottomSheet<int>(
      context: dialog,
      builder: (_) => const Text('Choice'),
    );
    await pumpEventQueue();
    Navigator.popUntil(dialog, ModalRoute.withName('/confirm'));
    await pumpEventQueue();
    expect(ui.hasText('Choice'), isFalse);
    expect(await sheet, isNull);
    expect(route.isCurrent, isTrue);
    Navigator.popUntil(dialog, (candidate) => candidate.isFirst);
    await pumpEventQueue();
    expect(ui.hasText('Confirm'), isFalse);
    expect(await answer, isNull);
    expect(ModalRoute.of(page)!.isCurrent, isTrue);
  });

  test('dismissed routes do not become the first route', () async {
    late ModalRoute<dynamic> modal;
    final answer = showDialog<void>(
      context: page,
      builder: (context) {
        modal = ModalRoute.of(context)!;
        return const Text('Confirm');
      },
    );
    await pumpEventQueue();
    Navigator.pop(page);
    await answer;
    expect(modal.isFirst, isFalse);
    expect(modal.canPop, isFalse);
  });

  test('replacing the first page completes its route with the result', () async {
    final home = ModalRoute.of(page)!;
    Navigator.of(page).pushReplacement<void, String>(
      MaterialPageRoute<void>(builder: (_) => const Text('New')),
      result: 'done',
    );
    expect(home.isActive, isFalse);
    expect(await home.popped, 'done');
    expect(ui.hasText('New'), isTrue);
  });

  test('the original page detaches when its navigator unmounts', () async {
    final home = ModalRoute.of(page)!;
    ui.app.unmount();
    expect(home.isActive, isFalse);
    expect(home.isCurrent, isFalse);
    expect(home.isFirst, isFalse);
    expect(await home.popped, isNull);
  });

  test(
    'a dismissed dialog cannot pop a replacement through a late callback',
    () async {
      late void Function() submit;
      final result = showDialog<String>(
        context: page,
        builder: (context) {
          submit = () {
            if (ModalRoute.of(context)?.isCurrent ?? false) {
              Navigator.of(context).pop('late');
            }
          };
          return const Dialog(child: Text('First'));
        },
      );
      await pumpEventQueue();
      final lateSubmit = submit;
      expect(ui.app.handleModalBack(), isTrue);
      expect(await result, isNull);
      final replacement = showDialog<bool>(
        context: page,
        builder: (_) => const Dialog(child: Text('Second')),
      );
      await pumpEventQueue();
      lateSubmit();
      await pumpEventQueue();
      expect(ui.hasText('Second'), isTrue);
      Navigator.of(page).pop(true);
      expect(await replacement, isTrue);
    },
  );

  test(
    'dialog and sheet expose distinct typed routes and topmost status',
    () async {
      final home = ModalRoute.of(page)!;
      late BuildContext dialog;
      late BuildContext sheet;
      const settings = RouteSettings(name: '/confirm', arguments: 42);
      final answer = showDialog<String>(
        context: page,
        routeSettings: settings,
        builder: (context) {
          dialog = context;
          return const AlertDialog(content: Text('Confirm'));
        },
      );
      await pumpEventQueue();
      final first = ModalRoute.of<String>(dialog)!;
      expect(first.settings, same(settings));
      expect(first.navigator, same(Navigator.of(dialog)));
      expect(first.isFirst, isFalse);
      expect(first.isCurrent, isTrue);
      expect(home.isCurrent, isFalse);
      expect(Navigator.canPop(dialog), isTrue);
      final number = showModalBottomSheet<int>(
        context: dialog,
        routeSettings: const RouteSettings(name: '/choice'),
        builder: (context) {
          sheet = context;
          return const Text('Choice');
        },
      );
      await pumpEventQueue();
      final second = ModalRoute.of<int>(sheet)!;
      expect(second.settings.name, '/choice');
      expect(second.isCurrent, isTrue);
      expect(ModalRoute.of(dialog), same(first));
      expect(first.isActive, isTrue);
      expect(first.isCurrent, isFalse);
      Navigator.of(sheet).pop(3);
      expect(await second.popped, 3);
      expect(await number, 3);
      expect(second.isActive, isFalse);
      expect(sheet.mounted, isFalse);
      expect(dialog.mounted, isTrue);
      expect(second.isCurrent, isFalse);
      expect(first.isCurrent, isTrue);
      Navigator.of(dialog).pop('yes');
      expect(await first.popped, 'yes');
      expect(await answer, 'yes');
      expect(first.navigator, isNull);
      expect(dialog.mounted, isFalse);
      expect(first.isCurrent, isFalse);
      expect(home.isCurrent, isTrue);
      expect(Navigator.canPop(page), isFalse);
    },
  );

  test('barrier dismissal detaches the modal and restores the page', () async {
    late BuildContext dialog;
    final result = showDialog<String>(
      context: page,
      useRootNavigator: false,
      builder: (context) {
        dialog = context;
        return const Text('Dismiss');
      },
    );
    await pumpEventQueue();
    final route = ModalRoute.of<String>(dialog)!;
    expect(route.navigator, same(Navigator.of(page)));
    await ui.emit(ui.ofType('Dialog').single.props['dismissEventId'] as String);
    expect(await result, isNull);
    expect(await route.popped, isNull);
    expect(route.isActive, isFalse);
    expect(dialog.mounted, isFalse);
    expect(ModalRoute.of(page)!.isCurrent, isTrue);
  });

  test('removing a nested navigator closes its local sheet', () async {
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    late BuildContext nested;
    final host = AppTester.widget(
      ValueListenableBuilder<bool>(
        valueListenable: visible,
        builder: (_, show, _) => show
            ? MaterialApp(
                home: Builder(
                  builder: (context) {
                    nested = context;
                    return const Text('Nested');
                  },
                ),
              )
            : const Text('Outer'),
      ),
    );
    addTearDown(host.app.unmount);
    final answer = showModalBottomSheet<int>(
      context: nested,
      builder: (_) => const Text('Sheet'),
    );
    await pumpEventQueue();
    expect(host.hasText('Sheet'), isTrue);
    visible.value = false;
    await pumpEventQueue();
    expect(host.hasText('Sheet'), isFalse);
    expect(await answer, isNull);
  });

  test(
    'unmount detaches open modal routes and cancels pending answers',
    () async {
      late ModalRoute<dynamic> route;
      final result = showDialog<bool>(
        context: page,
        builder: (context) {
          route = ModalRoute.of(context)!;
          return const Text('Open');
        },
      );
      await pumpEventQueue();
      ui.app.unmount();
      expect(route.isActive, isFalse);
      expect(route.isCurrent, isFalse);
      expect(await result, isNull);
      expect(await route.popped, isNull);
    },
  );
}
