import 'package:dart_not_native/testing.dart';
import 'package:dart_not_native/widgets.dart';
import 'package:dart_not_native_riverpod/dart_not_native_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final name = Provider((ref) => 'default');
final counter = NotifierProvider<Counter, int>(Counter.new);

class Counter extends Notifier<int> {
  @override
  int build() => 0;
  void increment() => state++;
}

class Example extends ConsumerWidget {
  const Example();
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    children: [
      Text('${ref.watch(name)} ${ref.watch(counter)}'),
      FilledButton(
        key: const ValueKey('add'),
        onPressed: ref.read(counter.notifier).increment,
        child: const Text('Add'),
      ),
      FilledButton(
        key: const ValueKey('reset'),
        onPressed: () => ref.invalidate(counter),
        child: const Text('Reset'),
      ),
    ],
  );
}

void main() {
  test('a retained nested scope follows a replacement parent', () async {
    final current = ValueNotifier('first');
    final nested = GlobalKey();
    addTearDown(current.dispose);
    final app = AppTester.widget(
      ValueListenableBuilder<String>(
        valueListenable: current,
        builder: (_, value, _) => ProviderScope(
          key: ValueKey(value),
          overrides: [name.overrideWithValue(value)],
          child: ProviderScope(key: nested, child: const Example()),
        ),
      ),
    );
    addTearDown(app.app.unmount);
    expect(app.texts, contains('first 0'));
    current.value = 'second';
    await pumpEventQueue();
    expect(app.texts, contains('second 0'));
    await app.tap('add');
    await pumpEventQueue();
    expect(app.texts, contains('second 1'));
  });

  test(
    'scopes isolate state, rebuild on changes and handle invalidation',
    () async {
      final a = AppTester.widget(
        ProviderScope(
          overrides: [name.overrideWithValue('local')],
          child: const Example(),
        ),
      );
      final b = AppTester.widget(const ProviderScope(child: Example()));
      addTearDown(a.app.unmount);
      addTearDown(b.app.unmount);
      expect(a.texts, contains('local 0'));
      await a.tap('add');
      await Future<void>.delayed(Duration.zero);
      expect(a.texts, contains('local 1'));
      expect(b.texts, contains('default 0'));
      await a.tap('reset');
      await Future<void>.delayed(Duration.zero);
      expect(a.texts, contains('local 0'));
    },
  );

  test(
    'conditional dependencies are released and scope disposes providers',
    () async {
      var cancelled = 0;
      var disposed = 0;
      final watched = Provider((ref) {
        ref.onCancel(() => cancelled++);
        ref.onDispose(() => disposed++);
        return 'visible';
      });
      final app = AppTester.widget(
        ProviderScope(
          overrides: [
            name.overrideWith((ref) {
              ref.onDispose(() => disposed++);
              return 'active';
            }),
          ],
          child: _Conditional(watched),
        ),
      );
      expect(app.texts, contains('visible'));
      await app.tap('hide');
      expect(cancelled, 1);
      app.app.unmount();
      expect(disposed, 2);
    },
  );
}

class _Conditional extends ConsumerStatefulWidget {
  const _Conditional(this.provider);
  final Provider<String> provider;
  @override
  ConsumerState<_Conditional> createState() => _ConditionalState();
}

class _ConditionalState extends ConsumerState<_Conditional> {
  bool visible = true;
  @override
  void initState() {
    super.initState();
    ref.read(name);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (visible) Text(ref.watch(widget.provider)),
      FilledButton(
        key: const ValueKey('hide'),
        onPressed: () => setState(() => visible = false),
        child: const Text('hide'),
      ),
    ],
  );
}
