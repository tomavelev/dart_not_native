/// A renderer that can use the original Dart object for a FAB hero tag.
abstract interface class LocalHeroTagHost {}

/// Keep the tag alive only as long as its node. If the tree is serialized,
/// use the same string representation as the other renderers.
class LocalHeroTag {
  const LocalHeroTag(this.value);

  final Object value;

  String toJson() => value.toString();
}
