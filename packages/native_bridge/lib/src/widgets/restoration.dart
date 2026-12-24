part of '../../widgets.dart';

/// App-owned restoration data. Persist [encode] with the app's preferred
/// storage and supply [RestorationController.fromJson] before mounting.
/// Only registered properties and explicitly requested route paths are saved.
class RestorationController extends ChangeNotifier {
  RestorationController({this.restoreNavigation = false});

  factory RestorationController.fromJson(
    String source, {
    bool restoreNavigation = false,
  }) {
    final raw = jsonDecode(source);
    if (raw is! Map ||
        raw['version'] != 1 ||
        raw['values'] is! Map<String, dynamic>) {
      throw const FormatException('Unsupported restoration snapshot');
    }
    return RestorationController(restoreNavigation: restoreNavigation)
      .._values.addAll(raw['values'] as Map<String, dynamic>);
  }

  /// Restore the active path stack of MaterialApp.routes. Do not opt in if
  /// paths contain secrets. A deep link takes precedence over saved paths.
  final bool restoreNavigation;
  final _values = <String, Object?>{};
  final _active = <String>{};

  String encode() => jsonEncode({'version': 1, 'values': _values});

  void _write(String key, Object? value) {
    if (_values.containsKey(key) && _values[key] == value) return;
    _values[key] = value;
    notifyListeners();
  }

  void _saveRoutes(String scope, NavigationState state) {
    if (!restoreNavigation) return;
    final paths = <String>[];
    for (final entry in state.history.take(state.index + 1)) {
      // A route that depends on an arbitrary argument cannot be reconstructed
      // from its path. Stop there, rather than saving a broken partial page.
      if (_namedArguments[entry] != null) break;
      paths.add(entry.path);
    }
    _write(jsonEncode(['routes', scope]), paths);
  }

  void _restoreRoutes(String scope, NavigationApp app) {
    if (!restoreNavigation) return;
    final paths = _values[jsonEncode(['routes', scope])];
    if (paths is! List) return;
    final router = app.router;
    for (var i = 0; i < paths.length; i++) {
      final path = paths[i];
      if (path is! String) break;
      final route = router.config.findByPath(path);
      if (route == null ||
          !route.matches(path) ||
          (route.guards?.isNotEmpty ?? false))
        break;
      final entry = RouteEntry(
        route: route,
        path: path,
        params: route.extractParams(path),
      );
      if (i == 0) {
        router.state.replace(entry);
      } else {
        router.state.push(entry);
      }
    }
  }
}

/// A namespace within an app's snapshot.
class RestorationBucket {
  RestorationBucket._(this._controller, this._path);
  final RestorationController _controller;
  final List<String> _path;

  RestorationBucket _child(String id) =>
      RestorationBucket._(_controller, [..._path, id]);

  String _key(String property) => jsonEncode(['property', ..._path, property]);
}

class _RestorationData extends InheritedWidget {
  const _RestorationData(this.bucket, {required super.child});
  final RestorationBucket bucket;

  @override
  bool updateShouldNotify(_RestorationData oldWidget) =>
      !identical(bucket._controller, oldWidget.bucket._controller) ||
      bucket._key('') != oldWidget.bucket._key('');
}

/// Supply a controller at the root or inherit one for a nested scope.
class RestorationScope extends StatelessWidget {
  const RestorationScope({
    super.key,
    required this.restorationId,
    this.controller,
    required this.child,
  });
  final String restorationId;
  final RestorationController? controller;
  final Widget child;

  static RestorationBucket? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RestorationData>()?.bucket;

  @override
  Widget build(BuildContext context) {
    final root = controller;
    final bucket = root == null
        ? maybeOf(context)?._child(restorationId)
        : RestorationBucket._(root, [restorationId]);
    return bucket == null ? child : _RestorationData(bucket, child: child);
  }
}

/// A value whose snapshot consists solely of JSON primitives.
abstract class RestorableProperty<T> extends ValueNotifier<T> {
  RestorableProperty(super.value);

  // Capture before the first restore, even when that bucket already has
  // data. A mounted property can later move to a bucket with no saved value.
  Object? _initial;
  bool _captured = false;

  void _restore(Map<String, Object?> values, String key) {
    final first = !_captured;
    if (first) {
      _initial = toPrimitives();
      _captured = true;
    }
    if (values.containsKey(key)) {
      restoreFromPrimitives(values[key]);
    } else if (!first) {
      restoreFromPrimitives(_initial);
    }
  }

  Object? toPrimitives();
  void restoreFromPrimitives(Object? data);
}

abstract class _Scalar<T> extends RestorableProperty<T> {
  _Scalar(super.value);
  @override
  Object? toPrimitives() => value;
  @override
  void restoreFromPrimitives(Object? data) {
    if (data is T) value = data;
  }
}

class RestorableInt extends _Scalar<int> {
  RestorableInt(super.value);
}

class RestorableDouble extends _Scalar<double> {
  RestorableDouble(super.value);
}

class RestorableString extends _Scalar<String> {
  RestorableString(super.value);
}

class RestorableBool extends _Scalar<bool> {
  RestorableBool(super.value);
}

/// A draft and its selection. Marked IME text is never restored as marked.
class RestorableTextEditingController
    extends RestorableProperty<TextEditingController> {
  RestorableTextEditingController({String? text})
    : super(TextEditingController(text: text)) {
    value.addListener(notifyListeners);
  }

  @override
  set value(TextEditingController next) {
    if (identical(next, value)) return;
    value.removeListener(notifyListeners);
    next.addListener(notifyListeners);
    super.value = next;
  }

  @override
  Object toPrimitives() => {
    'text': value.text,
    'base': value.selection.baseOffset,
    'extent': value.selection.extentOffset,
  };

  @override
  void restoreFromPrimitives(Object? data) {
    if (data case {
      'text': String text,
      'base': int base,
      'extent': int extent,
    }) {
      final valid =
          base >= 0 &&
          extent >= 0 &&
          base <= text.length &&
          extent <= text.length;
      value.value = TextEditingValue(
        text: text,
        selection: valid
            ? TextSelection(baseOffset: base, extentOffset: extent)
            : const TextSelection.collapsed(offset: -1),
      );
    }
  }

  @override
  void dispose() {
    value.dispose();
    super.dispose();
  }
}

/// Register properties in [restoreState]. Their owner still disposes them.
mixin RestorationMixin<T extends StatefulWidget> on State<T> {
  String? get restorationId;
  void restoreState(RestorationBucket? oldBucket, bool initialRestore);
  RestorationBucket? _bucket;
  bool _initialized = false;
  final _remove = <RestorableProperty<dynamic>, VoidCallback>{};

  void registerForRestoration(RestorableProperty<dynamic> property, String id) {
    final bucket = _bucket;
    if (bucket == null) return;
    final key = bucket._key(id);
    final store = bucket._controller;
    if (_remove.containsKey(property) || !store._active.add(key)) {
      throw StateError('Duplicate restoration property: $id');
    }
    void save() => store._write(key, property.toPrimitives());
    _remove[property] = () {
      property.removeListener(save);
      store._active.remove(key);
    };
    property._restore(store._values, key);
    property.addListener(save);
    store._values[key] = property.toPrimitives();
  }

  void unregisterFromRestoration(RestorableProperty<dynamic> property) =>
      _remove.remove(property)?.call();

  void _detach() {
    for (final remove in _remove.values) {
      remove();
    }
    _remove.clear();
  }

  void _bind() {
    final id = restorationId;
    final next = id == null
        ? null
        : RestorationScope.maybeOf(context)?._child(id);
    final previous = _bucket;
    if (_initialized &&
        identical(previous?._controller, next?._controller) &&
        previous?._key('') == next?._key(''))
      return;
    _detach();
    _bucket = next;
    restoreState(previous, !_initialized);
    _initialized = true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bind();
  }

  @override
  void didUpdateWidget(covariant T oldWidget) {
    super.didUpdateWidget(oldWidget);
    _bind();
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }
}
