part of '../../widgets.dart';

/// The order of a field or nested group within its nearest traversal group.
sealed class FocusOrder implements Comparable<FocusOrder> {
  const FocusOrder();
}

/// Lower numbers come first. Ties keep their widget order.
class NumericFocusOrder extends FocusOrder {
  const NumericFocusOrder(this.order)
    : assert(order > double.negativeInfinity && order < double.infinity);
  final double order;

  @override
  int compareTo(FocusOrder other) =>
      order.compareTo((other as NumericFocusOrder).order);
}

sealed class FocusTraversalPolicy {
  const FocusTraversalPolicy();
}

/// Visits ranked fields first, then unranked fields in widget order.
class OrderedTraversalPolicy extends FocusTraversalPolicy {
  const OrderedTraversalPolicy();
}

/// Visits fields in widget order, ignoring explicit ranks in this group.
class WidgetOrderTraversalPolicy extends FocusTraversalPolicy {
  const WidgetOrderTraversalPolicy();
}

/// Keeps the text fields in [child] together when traversing the form.
/// A nested group occupies one position in its parent's order.
class FocusTraversalGroup extends Widget {
  const FocusTraversalGroup({
    super.key,
    required this.child,
    this.policy,
    this.descendantsAreTraversable = true,
  });

  final Widget child;
  final FocusTraversalPolicy? policy;
  final bool descendantsAreTraversable;

  @override
  WidgetNode _render(_Owner owner) {
    final parent = owner._focusGroup;
    final group = _FocusGroup(
      ordered: policy is! WidgetOrderTraversalPolicy,
      skip: parent.skip || !descendantsAreTraversable,
    );
    owner._focusGroup = group;
    try {
      return _passOn(owner, this, child);
    } finally {
      owner._focusGroup = parent;
      parent.custom = true;
      // Each child gets the group's parent rank. Their consecutive indices
      // keep them together even when another group has the same rank.
      for (final field in group.resolve()) {
        parent.add(field);
      }
    }
  }
}

/// Assigns [order] to a text field or traversal group without moving it visually.
class FocusTraversalOrder extends Widget {
  const FocusTraversalOrder({
    super.key,
    required this.order,
    required this.child,
  });

  final FocusOrder order;
  final Widget child;

  @override
  WidgetNode _render(_Owner owner) {
    final group = owner._focusGroup;
    final previous = group.rank;
    group.custom = true;
    group.rank = order;
    try {
      return _passOn(owner, this, child);
    } finally {
      group.rank = previous;
    }
  }
}

typedef _FieldStop = ({FocusNode node, String id, bool skip});

/// Collect each group independently. The registration index breaks ties
/// explicitly because List.sort is not stable.
class _FocusGroup {
  _FocusGroup({this.ordered = true, this.skip = false});

  final bool ordered;
  final bool skip;
  bool custom = false;
  FocusOrder? rank;
  final _entries = <({FocusOrder? rank, int index, _FieldStop field})>[];

  void add(_FieldStop field) {
    _entries.add((rank: rank, index: _entries.length, field: field));
  }

  List<_FieldStop> resolve() {
    if (ordered && _entries.any((entry) => entry.rank != null)) {
      _entries.sort((a, b) {
        final x = a.rank;
        final y = b.rank;
        if (x == null && y != null) return 1;
        if (x != null && y == null) return -1;
        final result = x == null ? 0 : x.compareTo(y!);
        return result == 0 ? a.index.compareTo(b.index) : result;
      });
    }
    return [for (final entry in _entries) entry.field];
  }
}

extension _FieldTraversal on _Owner {
  /// Only a form that opted into traversal (or a modal) needs links on the
  /// wire. Resolve after building so forward references and keyed patches use
  /// this build's event IDs. An empty link is an explicit end of the form.
  WidgetNode _resolveFocus(WidgetNode root, {bool modal = false}) {
    final fields = _focusOrder = _focusGroup.resolve();
    if (fields.isEmpty || (!modal && !_focusGroup.custom)) return root;

    final links = <String, Map<String, dynamic>>{};
    final eligible = fields.where((field) => !field.skip);
    var previous = modal ? eligible.lastOrNull?.id : null;
    for (final (index, field) in fields.indexed) {
      links[field.id] = {
        'focusIndex': index + 1,
        'focusPrevious': previous ?? '',
        if (field.skip) 'focusSkip': true,
      };
      if (!field.skip) previous = field.id;
    }
    var next = modal ? eligible.firstOrNull?.id : null;
    for (final field in fields.reversed) {
      links[field.id]!['focusNext'] = next ?? '';
      if (!field.skip) next = field.id;
    }

    WidgetNode attach(WidgetNode node) {
      if (node.type == 'TextField') {
        final props = links[node.props['eventId']];
        if (props != null) return _withProps(node, props);
      }
      final children = node.children;
      if (children == null) return node;
      List<WidgetNode>? changed;
      for (var i = 0; i < children.length; i++) {
        final child = attach(children[i]);
        if (identical(child, children[i])) continue;
        (changed ??= children.toList())[i] = child;
      }
      if (changed == null) return node;
      return WidgetNode(type: node.type, props: node.props, children: changed);
    }

    return _withProps(attach(root), {'orderedFocus': true});
  }
}
