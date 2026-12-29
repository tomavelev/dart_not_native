import 'package:dart_not_native/widgets.dart';
import 'package:riverpod/riverpod.dart';
import 'package:riverpod/misc.dart';

export 'package:riverpod/riverpod.dart';

/// Owns a container for the lifetime of this scope. Change the key to
/// replace the initial overrides.
class ProviderScope extends StatefulWidget {
  const ProviderScope({
    super.key,
    required this.child,
    this.overrides = const [],
  });
  final Widget child;
  final List<Override> overrides;

  static ProviderContainer containerOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_Scope>()?.container ??
      (throw StateError('No ProviderScope above this consumer'));

  @override
  State<ProviderScope> createState() => _ScopeState();
}

class _ScopeState extends State<ProviderScope> {
  ProviderContainer? _parent;
  ProviderContainer? _container;

  @override
  Widget build(BuildContext context) {
    final parent = context.getInheritedWidgetOfExactType<_Scope>()?.container;
    // A keyed scope can survive a move to a different provider tree.
    // The old parent owns its descendants and may dispose them this frame.
    if (!identical(_parent, parent)) {
      _container?.dispose();
      _container = null;
      _parent = parent;
    }
    final container = _container ??= ProviderContainer(
      parent: parent,
      overrides: widget.overrides,
    );
    return _Scope(container, widget.child);
  }

  @override
  void dispose() {
    _container?.dispose();
    super.dispose();
  }
}

class _Scope extends InheritedWidget {
  const _Scope(this.container, Widget child) : super(child: child);
  final ProviderContainer container;
}

class WidgetRef {
  WidgetRef._(this._container, this._refresh);
  final ProviderContainer _container;
  final void Function() _refresh;
  final _subscriptions = <Object, ProviderSubscription<dynamic>>{};
  final _used = <Object>{};
  bool _building = false;

  T read<T>(ProviderListenable<T> provider) => _container.read(provider);
  void invalidate(ProviderOrFamily provider) => _container.invalidate(provider);

  T watch<T>(ProviderListenable<T> provider) {
    if (!_building) throw StateError('Use watch during build only');
    _used.add(provider);
    final sub = _subscriptions.putIfAbsent(
      provider,
      () => _container.listen<T>(provider, (_, _) => _refresh()),
    );
    return sub.read() as T;
  }

  void _prune() {
    _subscriptions.removeWhere((provider, sub) {
      if (_used.contains(provider)) return false;
      sub.close();
      return true;
    });
    _used.clear();
  }
}

abstract class ConsumerStatefulWidget extends StatefulWidget {
  const ConsumerStatefulWidget({super.key});
  @override
  ConsumerState createState();
}

abstract class ConsumerState<T extends ConsumerStatefulWidget>
    extends State<T> {
  WidgetRef? _ref;
  WidgetRef get ref =>
      _ref ??= WidgetRef._(ProviderScope.containerOf(context), () {
        if (mounted) setState(() {});
      });

  @override
  Widget buildWithContext(BuildContext context) {
    if (_ref?._container != ProviderScope.containerOf(context)) {
      _ref?._prune();
      _ref = null;
    }
    final current = ref;
    current._building = true;
    try {
      return build(context);
    } finally {
      current._building = false;
      current._prune();
    }
  }

  @override
  void dispose() {
    _ref?._prune();
    super.dispose();
  }
}

abstract class ConsumerWidget extends ConsumerStatefulWidget {
  const ConsumerWidget({super.key});
  Widget build(BuildContext context, WidgetRef ref);
  @override
  ConsumerState<ConsumerWidget> createState() => _ConsumerState();
}

class _ConsumerState extends ConsumerState<ConsumerWidget> {
  @override
  Widget build(BuildContext context) => widget.build(context, ref);
}
