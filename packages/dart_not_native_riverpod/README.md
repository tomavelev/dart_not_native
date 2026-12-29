# dart_not_native_riverpod

Use Riverpod 3 providers from a dart_not_native widget tree. The package
exports the Dart Riverpod API. Import it in place of flutter_riverpod in your
screens. Add both path dependencies as shown in [the integration guide](../../INTEGRATION.md).

```dart
import 'package:dart_not_native/widgets.dart';
import 'package:dart_not_native_riverpod/dart_not_native_riverpod.dart';

final count = NotifierProvider<Count, int>(Count.new);

class Count extends Notifier<int> {
  @override
  int build() => 0;

  void increment() => state++;
}

class Counter extends ConsumerWidget {
  const Counter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => FilledButton(
    onPressed: ref.read(count.notifier).increment,
    child: Text('Count: ${ref.watch(count)}'),
  );
}

void main() => runApp(const ProviderScope(child: MaterialApp(home: Counter())));
```

- A ProviderScope owns its container. Initial overrides apply when mounted.
  Change its key to create a fresh scope. A retained nested scope also gets a
  new container if its parent container changes.
- ConsumerWidget and ConsumerStatefulWidget support ref.watch during build,
  ref.read and ref.invalidate. A ConsumerState can read in initState.
- Consumers release unused watches after each build and all watches on
  disposal. A change requests a whole-tree render. Offstage consumers remain
  subscribed. WidgetRef.listen and Flutter-specific features such as TickerMode
  pausing are outside the current API.
- Run `flutter test` from this package to verify the adapter.
