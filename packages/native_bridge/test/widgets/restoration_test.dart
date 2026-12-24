import 'dart:async';
import 'dart:convert';
import 'package:dart_not_native/testing.dart';
import 'package:dart_not_native/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Draft extends StatefulWidget {
  const _Draft(this.label);
  final String label;
  @override
  State<_Draft> createState() => _DraftState();
}

class _DraftState extends State<_Draft> with RestorationMixin<_Draft> {
  final draft = RestorableTextEditingController();
  final count = RestorableInt(0);
  @override
  String get restorationId => 'editor';
  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(draft, 'draft');
    registerForRestoration(count, 'count');
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('${widget.label} ${count.value}'),
      TextField(key: const ValueKey('input'), controller: draft.value),
      TextButton(
        key: const ValueKey('increment'),
        onPressed: () => setState(() => count.value++),
        child: const Text('Increment'),
      ),
    ],
  );
  @override
  void dispose() {
    draft.dispose();
    count.dispose();
    super.dispose();
  }
}

void main() {
  AppTester mount(RestorationController store, GlobalKey<NavigatorState> nav) =>
      AppTester.widget(
        MaterialApp(
          navigatorKey: nav,
          restorationScopeId: 'demo',
          restorationController: store,
          routes: {
            '/': (_) => const _Draft('home'),
            '/next': (_) => const _Draft('next'),
          },
        ),
      );
  test('round trip a named stack, two drafts and their selections', () async {
    final store = RestorationController(restoreNavigation: true);
    final nav = GlobalKey<NavigatorState>();
    final first = mount(store, nav);
    await first.tap('increment');
    await first.emit('${first.eventIdOf("input")}_change', {
      'value': 'hello',
      'selectionBase': 4,
      'selectionExtent': 1,
    });
    unawaited(nav.currentState!.pushNamed('/next'));
    await pumpEventQueue();
    expect(first.hasText('next 0'), isTrue);
    await first.typeInto('input', 'next draft');
    final json = store.encode();
    first.app.unmount();
    final restored = RestorationController.fromJson(
      json,
      restoreNavigation: true,
    );
    final after = GlobalKey<NavigatorState>();
    final second = mount(restored, after);
    addTearDown(second.app.unmount);
    expect(second.hasText('next 0'), isTrue);
    expect(second.get('input').props['initialValue'], 'next draft');
    after.currentState!.pop();
    await pumpEventQueue();
    expect(second.hasText('home 1'), isTrue);
    final props = second.get('input').props;
    expect(props['initialValue'], 'hello');
    expect(props['selectionBase'], 4);
    expect(props['selectionExtent'], 1);
  });
  test('snapshots are opt-in and registrations are released', () async {
    final store = RestorationController();
    final nav = GlobalKey<NavigatorState>();
    final app = mount(store, nav);
    await app.typeInto('input', 'abc');
    unawaited(nav.currentState!.pushNamed('/next', arguments: 'private'));
    await pumpEventQueue();
    expect(store.encode(), isNot(contains('private')));
    app.app.unmount();
    final again = mount(store, GlobalKey<NavigatorState>());
    expect(again.get('input').props['initialValue'], 'abc');
    again.app.unmount();
  });
  test('bad versions fail and removed paths fall back to home', () {
    expect(
      () => RestorationController.fromJson('{"version":2,"values":{}}'),
      throwsFormatException,
    );
    final store = RestorationController.fromJson(
      jsonEncode({
        'version': 1,
        'values': {
          jsonEncode(['routes', 'demo']): ['/', '/removed'],
        },
      }),
      restoreNavigation: true,
    );
    final app = mount(store, GlobalKey<NavigatorState>());
    expect(app.hasText('home 0'), isTrue);
    app.app.unmount();
  });
  test(
    'a mounted editor keeps drafts separate across scopes and controllers',
    () async {
      final first = RestorationController();
      final second = RestorationController();
      final target = ValueNotifier((first, 'a'));
      addTearDown(target.dispose);
      final app = AppTester.widget(
        MaterialApp(
          home: ValueListenableBuilder<(RestorationController, String)>(
            valueListenable: target,
            builder: (_, current, _) => RestorationScope(
              controller: current.$1,
              restorationId: current.$2,
              child: _Draft(current.$2),
            ),
          ),
        ),
      );
      addTearDown(app.app.unmount);
      await app.tap('increment');
      await app.typeInto('input', 'draft A');
      target.value = (first, 'b');
      await pumpEventQueue();
      expect(app.hasText('b 0'), isTrue);
      expect(app.get('input').props['initialValue'] ?? '', '');
      await app.typeInto('input', 'draft B');
      target.value = (second, 'b');
      await pumpEventQueue();
      expect(second.encode(), isNot(contains('draft B')));
      expect(app.get('input').props['initialValue'] ?? '', '');
      target.value = (first, 'a');
      await pumpEventQueue();
      expect(app.hasText('a 1'), isTrue);
      expect(app.get('input').props['initialValue'], 'draft A');
      target.value = (first, 'b');
      await pumpEventQueue();
      expect(app.get('input').props['initialValue'], 'draft B');
    },
  );
}
