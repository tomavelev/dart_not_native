part of '../../widgets.dart';

/// Authentication autofill identifiers, matching Flutter's string values.
abstract final class AutofillHints {
  static const name = 'name';
  static const email = 'email';
  static const username = 'username';
  static const password = 'password';
  static const newPassword = 'newPassword';
}

/// Groups related fields for the Flutter host's autofill context.
/// Other renderers use their platform's field hints in the existing form.
class AutofillGroup extends Widget {
  const AutofillGroup({super.key, required this.child});
  final Widget child;

  @override
  WidgetNode _render(_Owner owner) =>
      _withProps(_passOn(owner, this, child), {'autofillGroup': true});
}

// ---------------------------------------------------------------------------
// Text input.
// ---------------------------------------------------------------------------

/// Holds a text field's value the Flutter way, so an app can read it (to add a
/// todo) and `clear()` it after. Its `text` seeds the field and is kept current
/// as the user types.
///
/// A [_version] counter separates an app-driven edit (`clear()`, or setting
/// [text]) from the user's own typing: only the former bumps it, and the field
/// node carries it, so a renderer can apply a clear that happens while the field
/// is focused without a re-render on every keystroke fighting the typing.
///
/// It is a [ChangeNotifier], as Flutter's is: listeners hear both kinds of
/// change. Setting [text] also redraws the field it is attached to, so a
/// `clear()` needs no `setState` around it.
class TextEditingController extends ChangeNotifier {
  TextEditingController({String? text})
    : _value = TextEditingValue(text: text ?? '');
  TextEditingController.fromValue(TextEditingValue? value)
    : _value = value ?? TextEditingValue.empty;
  // Two controllers can have the same version while holding different
  // edits. A renderer reusing a field must recognize a replacement.
  static int _nextId = 0;
  final int _controllerId = _nextId++;
  TextEditingValue _value;
  int _version = 0;
  _Owner? _owner;

  TextEditingValue get value => _value;
  set value(TextEditingValue next) {
    if (_value != next) _apply(next, writeBack: true);
  }

  String get text => value.text;
  set text(String text) => value = TextEditingValue(text: text);
  TextSelection get selection => value.selection;
  set selection(TextSelection next) {
    if (next.end > text.length) {
      throw RangeError.range(next.end, 0, text.length);
    }
    final range = value.composing;
    value = value.copyWith(
      selection: next,
      composing: next.start >= range.start && next.end <= range.end
          ? range
          : TextRange.empty,
    );
  }

  void clear() => value = const TextEditingValue(
    selection: TextSelection.collapsed(offset: 0),
  );
  void clearComposing() => value = value.copyWith(composing: TextRange.empty);

  // Even a completely rejected edit needs a write back to the native field.
  void _apply(TextEditingValue next, {required bool writeBack}) {
    final changed = _value != next;
    _value = next;
    if (writeBack) _version++;
    if (changed) notifyListeners();
    if (writeBack) _owner?._requestRebuild();
  }

  @override
  void dispose() {
    _owner = null;
    super.dispose();
  }
}

/// Asks for, or gives up, the keyboard on a field.
///
/// Flutter's `FocusNode` is a live object a field attaches itself to; here the
/// tree is the only thing that crosses to a renderer, so the ask travels as a
/// version. `requestFocus()` bumps it and the renderer focuses the field it
/// sits on; `unfocus()` bumps it the other way and the keyboard goes.
///
/// ```dart
/// final email = FocusNode();
/// ...
/// TextField(focusNode: email, ...)
/// ...
/// onPressed: email.requestFocus,
/// ```
///
/// Asking redraws the field the node is attached to, since the ask reaches
/// the renderer with the next tree.
class FocusNode extends ChangeNotifier {
  FocusNode({this.debugLabel, this.skipTraversal = false, this.canRequestFocus = true});

  final String? debugLabel;

  /// Exclude this field from traversal while allowing an explicit request.
  bool skipTraversal;
  bool canRequestFocus;

  int _version = 0;
  bool _wanted = true;
  bool _focused = false;
  _Owner? _owner;

  /// Counts every ask for focus, on any node, so two asks can be told apart
  /// by which came later.
  static int _asks = 0;

  /// When this node was last asked for focus, on that count; 0 for never,
  /// and after an [unfocus]. A text field does not need it - a renderer
  /// knows which field has the keyboard - but a [KeyboardListener] has
  /// nothing else to go on.
  int _askedAt = 0;
  bool _autofocused = false;

  /// Whether the last ask was for the keyboard rather than against it.
  bool get isRequested => _wanted;

  /// Whether the field this node sits on has the keyboard, as far as the
  /// renderer has reported.
  bool get hasFocus => _focused;
  bool get hasPrimaryFocus => _focused;

  /// Take the keyboard on the next render.
  void requestFocus([FocusNode? node]) {
    if (node != null) return node.requestFocus();
    _version++;
    _wanted = true;
    _askedAt = ++_asks;
    _owner?._requestRebuild();
  }

  /// Give it up on the next render.
  void unfocus() {
    _version++;
    _wanted = false;
    _askedAt = 0;
    _owner?._requestRebuild();
  }

  void _report(bool focused) {
    if (_focused == focused) return;
    _focused = focused;
    if (focused) {
      FocusManager.instance._primary = this;
    } else if (identical(FocusManager.instance._primary, this)) {
      FocusManager.instance._primary = null;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _owner = null;
    if (identical(FocusManager.instance._primary, this)) {
      FocusManager.instance._primary = null;
    }
    super.dispose();
  }
}

/// Knows which [FocusNode] has the keyboard, for
/// `FocusManager.instance.primaryFocus?.unfocus()`.
class FocusManager {
  FocusManager._();
  static final FocusManager instance = FocusManager._();

  FocusNode? _primary;

  /// The focused node, including an implicit node owned by a text field.
  FocusNode? get primaryFocus => _primary;
}

/// What `FocusScope.of(context)` answers with.
class FocusScopeNode {
  const FocusScopeNode._(this._owner);
  final _Owner _owner;

  bool get hasFocus => FocusManager.instance._primary != null;

  /// Gives up the keyboard, if the field holding it has a [FocusNode].
  void unfocus() => FocusManager.instance._primary?.unfocus();

  /// Moves the keyboard to [node]'s field.
  void requestFocus([FocusNode? node]) => node?.requestFocus();

  /// Advances in the topmost modal or the current page. Fields follow their
  /// traversal group order, wrapping after the last eligible field.
  /// Returns false if there is no other editable, traversable field.
  bool nextFocus() => _owner._moveFocus(1);

  /// As [nextFocus], the other way.
  bool previousFocus() => _owner._moveFocus(-1);
}

/// A part of the screen that can take the keyboard's focus, as Flutter's
/// `Focus` is: a stop for the Tab key, outlined while it has focus, which
/// [focusNode]'s `requestFocus()` gives it and `unfocus()` takes away, and
/// which tells [onFocusChange] - and [focusNode]'s `hasFocus` - when it has
/// focus and when not. It has it while anything inside it does, a button
/// included. [autofocus] takes it on first showing.
///
/// Drawn on the web, in the Flutter host and on Android, which shows its
/// focus highlight only while a keyboard moves the focus. iOS keeps its
/// controls' own keyboard focus, and a [Focus] there is its child.
class Focus extends Widget {
  const Focus({
    super.key,
    required this.child,
    this.focusNode,
    this.autofocus = false,
    this.onFocusChange,
    this.canRequestFocus = true,
    this.skipTraversal = false,
    this.debugLabel,
  });

  final Widget child;
  final FocusNode? focusNode;
  final bool autofocus;
  final ValueChanged<bool>? onFocusChange;

  /// False makes it no stop for the keyboard; [skipTraversal] passes it
  /// over with the Tab key, though it can still be asked for focus.
  final bool canRequestFocus;
  final bool skipTraversal;
  final String? debugLabel;

  @override
  WidgetNode _render(_Owner owner) {
    final node = owner._focusFor(focusNode);
    node._owner = owner;
    final bindings = EventBindings.required;
    final id = _idOf(key);
    final eventId = bindings.allocate(key: id == null ? null : '$id.focus');
    final changed = onFocusChange;
    bindings.on(eventId, (data) {
      final focused = data['focused'] == true;
      final was = node.hasFocus;
      node._report(focused);
      if (was != focused) changed?.call(focused);
    });
    final box = UIBuilder.box(
      id: id,
      child: _passOn(owner, this, child),
    );
    final ready = canRequestFocus && node.canRequestFocus;
    return WidgetNode(
      type: box.type,
      props: {
        ...box.props,
        'focusEventId': eventId,
        if (ready) 'focusable': true,
        if (ready && (skipTraversal || node.skipTraversal)) 'focusSkip': true,
        if (ready && autofocus) 'autofocus': true,
        // Version 0 is "never asked", as for a field.
        if (ready && node._version > 0) 'focusVersion': node._version,
        if (ready && node._version > 0 && !node._wanted)
          'focusRequested': false,
      },
      children: box.children,
    );
  }
}

/// Flutter's entry to the focus tree, for the two calls apps make on it.
abstract final class FocusScope {
  static FocusScopeNode of(BuildContext context) =>
      FocusScopeNode._(_ownerOf(context));
}

/// What the keyboard's return key says and does.
///
/// The renderer uses the requested key where available. Android has no
/// Continue, Join, Route or Emergency Call key. iOS has no None or Previous
/// key, but Previous still moves focus backwards.
enum TextInputAction {
  none,
  unspecified,

  /// Closes the keyboard.
  done,
  go,
  search,
  send,

  /// Moves to the next field in traversal order.
  next,

  /// Moves back to the preceding field.
  previous,
  continueAction,
  join,
  route,
  emergencyCall,
  newline,
}

/// Which keyboard a field raises.
class TextInputType {
  const TextInputType._(this._name) : signed = false;

  /// A number pad with optional decimal input. Flutter also supports [signed].
  const TextInputType.numberWithOptions({bool? signed, bool? decimal})
    : _name = decimal == true ? 'decimal' : 'number',
      signed = signed ?? false;

  final String _name;
  final bool signed;

  static const TextInputType text = TextInputType._('text');
  static const TextInputType multiline = TextInputType._('multiline');
  static const TextInputType number = TextInputType._('number');
  static const TextInputType phone = TextInputType._('phone');
  static const TextInputType emailAddress = TextInputType._('email');
  static const TextInputType url = TextInputType._('url');

  // Flutter can distinguish these keyboards. Other hosts fall back to text.
  static const TextInputType datetime = TextInputType._('datetime');
  static const TextInputType visiblePassword = TextInputType._('visiblePassword');
  static const TextInputType name = TextInputType._('name');
  static const TextInputType streetAddress = TextInputType._('streetAddress');
  static const TextInputType none = TextInputType._('none');

  @override
  bool operator ==(Object other) =>
      other is TextInputType && other._name == _name && other.signed == signed;
  @override
  int get hashCode => Object.hash(_name, signed);
}

/// Which letters the keyboard capitalises on its own.
enum TextCapitalization { words, sentences, characters, none }

/// Where a field's label sits - the slice of Flutter's `FloatingLabelBehavior`
/// the protocol carries.
enum FloatingLabelBehavior {
  /// Above the field, as plain text, on every renderer.
  never,

  /// In the field's outline, rising out of the way once the field has focus or
  /// a value. What Flutter does, and what Material and the web do. The native
  /// iOS renderer keeps the label above the field, since UIKit has no floating
  /// label and iOS forms do not use one.
  auto,

  /// Always raised on Flutter. Other hosts draw this as [auto].
  always,
}

/// The outline of a field: none ([InputBorder.none]), a line under it
/// ([UnderlineInputBorder]) or a box around it ([OutlineInputBorder]). The
/// kind travels to the renderer, with the side's colour and width where the
/// app chose them and an outline's radius; a field given no border keeps its
/// platform's own.
class InputBorder {
  const InputBorder({this.borderSide = BorderSide.none});
  final BorderSide borderSide;
  static const InputBorder none = InputBorder();
}

class OutlineInputBorder extends InputBorder {
  const OutlineInputBorder({
    super.borderSide = const BorderSide(),
    this.borderRadius = const BorderRadius.all(Radius.circular(4.0)),
    this.gapPadding = 4.0,
  });
  final BorderRadius borderRadius;
  final double gapPadding;
}

class UnderlineInputBorder extends InputBorder {
  const UnderlineInputBorder({
    super.borderSide = const BorderSide(),
    this.borderRadius = const BorderRadius.only(
      topLeft: Radius.circular(4.0),
      topRight: Radius.circular(4.0),
    ),
  });
  final BorderRadius borderRadius;
}

/// App-wide defaults for the decoration properties drawn by text fields.
/// Set these on [ThemeData.inputDecorationTheme]. A field's own values win.
class InputDecorationTheme {
  const InputDecorationTheme({
    this.border,
    this.enabledBorder,
    this.focusedBorder,
    this.errorBorder,
    this.disabledBorder,
    this.filled,
    this.fillColor,
    this.contentPadding,
    this.hintStyle,
    this.labelStyle,
    this.helperStyle,
  });

  final InputBorder? border;
  final InputBorder? enabledBorder;
  final InputBorder? focusedBorder;
  final InputBorder? errorBorder;
  final InputBorder? disabledBorder;
  final bool? filled;
  final Color? fillColor;
  final EdgeInsetsGeometry? contentPadding;
  final TextStyle? hintStyle;
  final TextStyle? labelStyle;
  final TextStyle? helperStyle;
}

typedef InputDecorationThemeData = InputDecorationTheme;

/// What surrounds the text of a field: its label, hint, helper and error, and
/// an icon at either end.
///
/// Those travel, and so does the field's look: whether it is [filled] and
/// with what ([fillColor]), its outline ([border], or [enabledBorder] when
/// that is given - the kind, and the side's colour and width where the app
/// chose them), the colour and width of the outline when the field is
/// focused ([focusedBorder]), in error ([errorBorder]) and disabled
/// ([disabledBorder]) - the kind is the resting one's - the room inside it
/// ([contentPadding]), and the colour, size and weight of the label, the
/// hint and the helper ([labelStyle], [hintStyle], [helperStyle]). A
/// focused field in error is drawn with [errorBorder]; the floated label's
/// own style is the renderer's.
class InputDecoration {
  const InputDecoration({
    this.icon,
    this.label,
    this.labelText,
    this.labelStyle,
    this.helperText,
    this.helperStyle,
    this.helperMaxLines,
    this.hintText,
    this.hintStyle,
    this.errorText,
    this.errorStyle,
    this.errorMaxLines,
    this.floatingLabelBehavior = FloatingLabelBehavior.auto,
    this.isDense,
    this.contentPadding,
    this.prefixIcon,
    this.prefixText,
    this.suffixIcon,
    this.suffixText,
    this.counterText,
    this.filled,
    this.fillColor,
    this.border,
    this.enabledBorder,
    this.focusedBorder,
    this.errorBorder,
    this.focusedErrorBorder,
    this.disabledBorder,
    this.enabled = true,
    this.alignLabelWithHint,
  });

  /// A decoration with nothing in it. Flutter's has no outline either; this
  /// one keeps the platform's unless it is built with `border:
  /// InputBorder.none` through the ordinary constructor.
  const InputDecoration.collapsed({required this.hintText, this.hintStyle})
    : icon = null,
      label = null,
      labelText = null,
      labelStyle = null,
      helperText = null,
      helperStyle = null,
      helperMaxLines = null,
      errorText = null,
      errorStyle = null,
      errorMaxLines = null,
      floatingLabelBehavior = FloatingLabelBehavior.auto,
      isDense = null,
      contentPadding = null,
      prefixIcon = null,
      prefixText = null,
      suffixIcon = null,
      suffixText = null,
      counterText = null,
      filled = null,
      fillColor = null,
      border = null,
      enabledBorder = null,
      focusedBorder = null,
      errorBorder = null,
      focusedErrorBorder = null,
      disabledBorder = null,
      enabled = true,
      alignLabelWithHint = null;

  /// Drawn before the field, outside it, as it is: any widget, with its own
  /// taps.
  final Widget? icon;

  /// A label as a widget; its text is what travels.
  final Widget? label;
  final String? labelText;
  final TextStyle? labelStyle;
  final String? helperText;
  final TextStyle? helperStyle;
  final int? helperMaxLines;
  final String? hintText;
  final TextStyle? hintStyle;
  final String? errorText;
  final TextStyle? errorStyle;
  final int? errorMaxLines;

  /// Whether [labelText] floats in the field's outline or sits above it.
  final FloatingLabelBehavior floatingLabelBehavior;
  final bool? isDense;
  final EdgeInsetsGeometry? contentPadding;

  /// An icon at the start of the field: an [Icon].
  final Widget? prefixIcon;
  final String? prefixText;

  /// An icon at the end of the field: an [Icon], or an [IconButton] whose
  /// `onPressed` runs when it is tapped - a clear button, a show-password eye.
  final Widget? suffixIcon;
  final String? suffixText;
  final String? counterText;
  final bool? filled;
  final Color? fillColor;
  final InputBorder? border;
  final InputBorder? enabledBorder;
  final InputBorder? focusedBorder;
  final InputBorder? errorBorder;
  final InputBorder? focusedErrorBorder;
  final InputBorder? disabledBorder;
  final bool enabled;
  final bool? alignLabelWithHint;

  InputDecoration copyWith({
    Widget? icon,
    Widget? label,
    String? labelText,
    String? helperText,
    String? hintText,
    String? errorText,
    FloatingLabelBehavior? floatingLabelBehavior,
    Widget? prefixIcon,
    Widget? suffixIcon,
    String? counterText,
    bool? filled,
    Color? fillColor,
    InputBorder? border,
    bool? enabled,
  }) => InputDecoration(
    icon: icon ?? this.icon,
    label: label ?? this.label,
    labelText: labelText ?? this.labelText,
    labelStyle: labelStyle,
    helperText: helperText ?? this.helperText,
    helperStyle: helperStyle,
    helperMaxLines: helperMaxLines,
    hintText: hintText ?? this.hintText,
    hintStyle: hintStyle,
    errorText: errorText ?? this.errorText,
    errorStyle: errorStyle,
    errorMaxLines: errorMaxLines,
    floatingLabelBehavior: floatingLabelBehavior ?? this.floatingLabelBehavior,
    isDense: isDense,
    contentPadding: contentPadding,
    prefixIcon: prefixIcon ?? this.prefixIcon,
    prefixText: prefixText,
    suffixIcon: suffixIcon ?? this.suffixIcon,
    suffixText: suffixText,
    counterText: counterText ?? this.counterText,
    filled: filled ?? this.filled,
    fillColor: fillColor ?? this.fillColor,
    border: border ?? this.border,
    enabledBorder: enabledBorder,
    focusedBorder: focusedBorder,
    errorBorder: errorBorder,
    focusedErrorBorder: focusedErrorBorder,
    disabledBorder: disabledBorder,
    enabled: enabled ?? this.enabled,
    alignLabelWithHint: alignLabelWithHint,
  );
}

/// Extract the glyph, action and accessible label through padding.
(IconData?, VoidCallback?, String?) _fieldIcon(Widget? widget) => switch (widget) {
  Icon() => (widget.icon, null, null),
  IconButton() => (
    widget.icon is Icon ? (widget.icon as Icon).icon : null,
    widget.onPressed, widget.tooltip,
  ),
  InkWell() => (
    widget.child is Icon ? (widget.child as Icon).icon : null,
    widget.onTap, null,
  ),
  GestureDetector() => (
    widget.child is Icon ? (widget.child as Icon).icon : null,
    widget.onTap, null,
  ),
  Padding() => _fieldIcon(widget.child),
  _ => (null, null, null),
};

/// A field of text: Flutter's `TextField`, drawn by the platform's own.
///
/// [onFocus] and [onBlur] are this framework's additions; in Flutter the same
/// thing is a listener on a [FocusNode], which works here as well.
class TextField extends Widget {
  const TextField({
    super.key,
    this.controller,
    this.inputFormatters,
    this.focusNode,
    this.decoration = const InputDecoration(),
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.style,
    this.textAlign = TextAlign.start,
    this.readOnly = false,
    this.autofocus = false,
    this.obscureText = false,
    this.autofillHints = const <String>[],
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.enableInteractiveSelection,
    this.cursorColor,
    this.cursorWidth = 2.0,
    this.cursorHeight,
    this.cursorRadius,
    this.showCursor,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.onChanged,
    this.onEditingComplete,
    this.onSubmitted,
    this.enabled,
    this.onTap,
    this.onFocus,
    this.onBlur,
  });
  final TextEditingController? controller;
  final List<TextInputFormatter>? inputFormatters;

  /// Asks for the keyboard from the app's side - see [FocusNode].
  final FocusNode? focusNode;
  final InputDecoration? decoration;
  final TextInputType? keyboardType;

  /// Defaults to Done for a single line and Newline for multiline input.
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;

  /// The style of what is typed: its colour, size and weight travel. The
  /// rest of a [TextStyle] - the family, the spacing, the decoration - does
  /// not, and the hint stays the renderer's grey.
  final TextStyle? style;
  final TextAlign textAlign;

  /// Shows its value and takes a tap but not typing: the field that opens a
  /// date picker from [onTap].
  final bool readOnly;

  /// Takes the keyboard the first time the field is drawn, for a screen whose
  /// whole point is a field: a search, a single-question form.
  final bool autofocus;
  final bool obscureText;

  /// Allow keyboard autocorrection where the input type supports it.
  final bool autocorrect;

  /// Allow keyboard suggestions. The platform and keyboard decide which
  /// suggestions they can suppress independently of autocorrection.
  final bool enableSuggestions;

  /// Ordered platform hints. An empty list supplies no hints, null opts out.
  final Iterable<String>? autofillHints;

  /// The Flutter host supports selection and caret options. Other hosts
  /// use their platform field's selection and caret defaults.
  final bool? enableInteractiveSelection;

  /// The caret's colour (and, on iOS, the selection's); on Android from
  /// Android 10.
  final Color? cursorColor;
  final double cursorWidth;
  final double? cursorHeight;
  final Radius? cursorRadius;
  final bool? showCursor;

  /// Null lets the field grow with its text on Flutter. Hosts that need a
  /// finite limit use at least four lines or [minLines], whichever is larger.
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onEditingComplete;
  final ValueChanged<String>? onSubmitted;
  final bool? enabled;
  final VoidCallback? onTap;
  final VoidCallback? onFocus;
  final VoidCallback? onBlur;

  /// How the field looks, where the app said: the style of what is typed,
  /// what the field is filled with, its outline and the room inside it.
  /// Nothing for a field that says none of it, which is then the renderer's.
  Map<String, dynamic> _look(_Owner owner) {
    final style = this.style;
    final decoration = this.decoration;
    final inheritTheme = decoration != null && decoration is! _ErrorOnlyDecoration;
    final defaults = inheritTheme ? _themeOf(owner).inputDecorationTheme : null;
    final material = owner.host.renderer is MaterialTextFieldHost;
    final filled = decoration?.filled ?? defaults?.filled;
    final fillColor = decoration?.fillColor ?? defaults?.fillColor;
    // Resolve each property before choosing the resting border.
    final border =
        decoration?.enabledBorder ??
        defaults?.enabledBorder ??
        decoration?.border ??
        defaults?.border;
    final side = border?.borderSide;
    // A side nobody chose is Flutter's placeholder - black, one wide - which
    // a theme replaces there and a renderer replaces here.
    bool picked(BorderSide? side) =>
        side != null && side != const BorderSide() && side != BorderSide.none;
    final chosen = picked(side);
    final padding =
        (decoration?.contentPadding ?? defaults?.contentPadding)?._resolved._ltrb;
    // What a state's outline changes: its colour and width, where chosen.
    Map<String, dynamic> state(String name, InputBorder? border) {
      final side = border?.borderSide;
      if (!picked(side)) return const {};
      return {
        '${name}BorderColor': side!.color._hex,
        '${name}BorderWidth': side.width,
      };
    }

    Map<String, dynamic>? text(TextStyle? style) {
      if (style == null) return null;
      final said = {
        'color': ?style.color?._hex,
        'fontSize': ?style.fontSize,
        'fontWeight': ?style.fontWeight?.value,
      };
      return said.isEmpty ? null : said;
    }

    return {
      'textColor': ?style?.color?._hex,
      'fontSize': ?style?.fontSize,
      'fontWeight': ?style?.fontWeight?.value,
      if (!material && (filled ?? false))
        'fillColor': (fillColor ??
                _themeOf(owner).colorScheme.onSurface.withOpacity(0.06))
            ._hex,
      if (material) ...{
        if (inheritTheme) ...{
          if (border == null) 'useThemeBorder': true,
          'useThemeFill': true,
          'filled': ?filled,
          'fillColor': ?fillColor?._hex,
        },
        'isDense': ?decoration?.isDense,
        'alignLabelWithHint': ?decoration?.alignLabelWithHint,
        'prefixText': ?decoration?.prefixText,
        'suffixText': ?decoration?.suffixText,
        'counterText': ?decoration?.counterText,
        'helperMaxLines': ?decoration?.helperMaxLines,
        'errorStyle': ?text(decoration?.errorStyle),
        if (decoration?.floatingLabelBehavior == FloatingLabelBehavior.always)
          'alwaysFloatLabel': true,
      },
      if (border != null)
        'border': switch (border) {
          OutlineInputBorder() => 'outline',
          UnderlineInputBorder() => 'underline',
          _ => 'none',
        },
      if (chosen) 'borderColor': side!.color._hex,
      if (chosen) 'borderWidth': side!.width,
      if (border is OutlineInputBorder)
        'borderRadius': border.borderRadius.topLeft.x,
      ...state('focused', decoration?.focusedBorder ?? defaults?.focusedBorder),
      ...state('error', decoration?.errorBorder ?? defaults?.errorBorder),
      ...state(
        'disabled',
        decoration?.disabledBorder ?? defaults?.disabledBorder,
      ),
      'contentPadding': ?padding,
      'hintStyle': ?text(decoration?.hintStyle ?? defaults?.hintStyle),
      'labelStyle': ?text(decoration?.labelStyle ?? defaults?.labelStyle),
      'helperStyle': ?text(decoration?.helperStyle ?? defaults?.helperStyle),
    };
  }

  @override
  WidgetNode _render(_Owner owner) {
    final bindings = EventBindings.required;
    assert(_checkProperties(owner, this));
    final formats = inputFormatters ?? const <TextInputFormatter>[];
    // A renderer-side cap would discard part of a paste before a formatter
    // can remove separators. Keep the counter but limit the final edit here.
    final limit = maxLength;
    final limitAfterFormatting =
        formats.isNotEmpty && limit != null && limit > 0;
    final controller =
        this.controller ??
        (formats.isEmpty ? null : owner._formattedController());
    final focusNode = owner._focusFor(this.focusNode);
    controller?._owner = owner;
    // The controller tracks the value as it is typed (without bumping its
    // version, so no forced re-render per keystroke); the field's own callback
    // still runs. The node carries the version, so a renderer can tell an
    // app-driven clear() from the user's own typing.
    void handleEdit(Map<String, dynamic> data) {
      final incoming = TextEditingValue._event(data);
      final previous = controller?.value ?? TextEditingValue.empty;
      var next = incoming;
      // Leave marked text alone until the input method commits it.
      if (incoming.composing.isCollapsed &&
          (incoming.text != previous.text || !previous.composing.isCollapsed)) {
        for (final formatter in formats) {
          next = formatter.formatEditUpdate(previous, next);
        }
        if (limitAfterFormatting) {
          final text = next.text.characters.take(limit).toString();
          if (text.length < next.text.length &&
              previous.composing.isCollapsed &&
              previous.selection.isCollapsed &&
              previous.text.characters.length == limit) {
            // Reject an insertion at capacity instead of deleting the suffix.
            next = previous;
          } else if (text.length < next.text.length) {
            final selection = next.selection;
            next = TextEditingValue(
              text: text,
              selection: TextSelection(
                baseOffset: math.min(selection.baseOffset, text.length),
                extentOffset: math.min(selection.extentOffset, text.length),
              ),
            );
          }
        }
      }
      controller?._apply(next, writeBack: next != incoming);
      if (controller == null || next.text != previous.text) {
        onChanged?.call(next.text);
      }
    }

    void Function(String)? handleSubmitted;
    if (onSubmitted != null || onEditingComplete != null) {
      handleSubmitted = (value) {
        // "Next" said from here means the field after this one.
        owner._submitting = focusNode;
        try {
          onEditingComplete?.call();
          onSubmitted?.call(value);
        } finally {
          owner._submitting = null;
        }
      };
    }
    final id = _idOf(key);
    // A modal can reuse a local key from the page or another modal.
    // Keep callbacks and traversal links distinct across those layers.
    final fieldId = bindings.allocate(key: id);
    final overlay = owner._buildingOverlay;
    final eventId = overlay == null ? fieldId : '${overlay.id}:$fieldId';
    if (owner._hidden == 0) {
      final group = owner._focusGroup;
      if (focusNode.skipTraversal || !focusNode.canRequestFocus) {
        group.custom = true;
      }
      group.add((
        node: focusNode,
        id: eventId,
        skip: group.skip ||
            !(enabled ?? this.decoration?.enabled ?? true) ||
            readOnly ||
            !focusNode.canRequestFocus ||
            focusNode.skipTraversal,
      ));
    }
    if (controller != null || onChanged != null) {
      bindings.on('${eventId}_change', handleEdit);
    }
    bindings.onText(
      eventId,
      onSubmitted: handleSubmitted,
      onFocus: () {
        if (!owner._alive || focusNode._owner != owner) return;
        focusNode._report(true);
        onFocus?.call();
      },
      onBlur: () {
        if (!owner._alive || focusNode._owner != owner) return;
        focusNode._report(false);
        onBlur?.call();
      },
    );
    final tap = onTap;
    if (tap != null) bindings.onTap('${eventId}_tap', tap);
    final decoration = this.decoration;
    final (prefix, _, _) = _fieldIcon(decoration?.prefixIcon);
    final (suffix, suffixTap, suffixTooltip) = _fieldIcon(decoration?.suffixIcon);
    if (suffix != null && suffixTap != null) {
      bindings.onTap('${eventId}_suffix', suffixTap);
    }
    final label = decoration?.labelText ?? _stringOf(decoration?.label, owner);
    final material = owner.host.renderer is MaterialTextFieldHost;
    final keyboard = switch (keyboardType?._name) {
      'datetime' || 'visiblePassword' || 'name' || 'streetAddress' || 'none' ||
      'text' when !material => null,
      final type => type,
    };
    final align = _textAlignName(textAlign, owner);
    final field = WidgetNode(
      type: 'TextField',
      props: {
        ..._look(owner),
        if (material) ...{
          if (keyboardType?.signed == true) 'signed': true,
          'enableInteractiveSelection': ?enableInteractiveSelection,
          'showCursor': ?showCursor,
          if (cursorWidth != 2.0) 'cursorWidth': cursorWidth,
          'cursorHeight': ?cursorHeight,
          if (cursorRadius case final radius?)
            'cursorRadius': [radius.x, radius.y],
          if (maxLines == null) 'unboundedLines': true,
        },
        if (cursorColor != null) 'cursorColor': cursorColor!._hex,
        'hint': decoration?.hintText ?? '',
        'eventId': eventId,
        if (id != null) 'id': id,
        if (label != null) 'label': label,
        if (label != null &&
            decoration!.floatingLabelBehavior == FloatingLabelBehavior.never)
          'floatingLabel': false,
        if (decoration?.errorText != null) 'error': decoration!.errorText,
        'errorMaxLines': ?decoration?.errorMaxLines,
        'obscureText': obscureText,
        if (autofillHints == null || autofillHints!.isNotEmpty)
          'autofillHints': autofillHints?.toList(),
        if (!autocorrect) 'autocorrect': false,
        if (!enableSuggestions) 'enableSuggestions': false,
        'enabled': enabled ?? decoration?.enabled ?? true,
        if (controller != null) 'initialValue': controller.text,
        if (controller != null) 'controllerId': controller._controllerId,
        if (controller != null) 'valueVersion': controller._version,
        if (controller != null && controller.selection.isValid) ...{
          'selectionBase': controller.selection.baseOffset,
          'selectionExtent': controller.selection.extentOffset,
        },
        if (autofocus) 'autofocus': true,
        // Version 0 is "never asked": a field holding a node nobody has
        // called yet must not take the keyboard on first render.
        if (focusNode._version > 0) 'focusVersion': focusNode._version,
        if (focusNode._version > 0 && !focusNode._wanted)
          'focusRequested': false,
        'maxLines': maxLines ?? math.max(minLines ?? 1, 4),
        if (minLines != null) 'minLines': minLines,
        'textInputAction': textInputAction?.name ??
            (maxLines != 1 && !obscureText ? 'newline' : 'done'),
        'keyboardType': ?keyboard,
        if (readOnly) 'readOnly': true,
        if (tap != null) 'tappable': true,
        if (decoration?.helperText != null) 'helper': decoration!.helperText,
        if (prefix != null) 'prefixIcon': prefix.codePoint,
        if (suffix != null) 'suffixIcon': suffix.codePoint,
        if (suffix != null && suffixTap != null) 'suffixTappable': true,
        if (suffixTooltip != null) 'suffixTooltip': suffixTooltip,
        if (limitAfterFormatting)
          'counterMaxLength': limit
        else if (limit != null)
          'maxLength': limit,
        if (textCapitalization != TextCapitalization.none)
          'textCapitalization': textCapitalization.name,
        if (align != null) 'textAlign': align,
      },
    );
    // `InputDecoration.icon` stands outside the field, before it, and is any
    // widget at all - a button that opens a scanner, as often as a glyph. The
    // platform's field has no such place, so it is laid out here: the icon,
    // then the field in the room that is left.
    final icon = decoration?.icon;
    if (icon == null) return field;
    // Laid out as the widgets an app would write, so the row fills the width
    // it is given and the field takes what the icon leaves, on every renderer.
    return owner.inSlot(
      'decorated',
      () => Row(
        children: [
          icon,
          const SizedBox(width: 16),
          Expanded(child: _NodeWidget((_) => field)),
        ],
      )._render(owner),
    );
  }
}

// ---------------------------------------------------------------------------
// Forms, Flutter's way: a Form above, FormFields below, a GlobalKey to reach
// the FormState.
// ---------------------------------------------------------------------------

/// Checks a field's value, answering the error to show or null when it is
/// fine.
typedef FormFieldValidator<T> = String? Function(T? value);

/// Receives a field's value when the form is saved.
typedef FormFieldSetter<T> = void Function(T? newValue);

/// Builds a form field's widget from its state.
typedef FormFieldBuilder<T> = Widget Function(FormFieldState<T> field);

/// When a field checks itself without being asked.
enum AutovalidateMode {
  /// Only when `validate()` is called.
  disabled,

  /// On every build.
  always,

  /// On every build once the user has changed the field.
  onUserInteraction,

  /// Flutter validates when the field loses focus; drawn here as
  /// [onUserInteraction], the nearest thing a rebuild can know.
  onUnfocus,
}

class _FormScope extends InheritedWidget {
  const _FormScope({required this.form, required super.child});
  final FormState form;

  @override
  bool updateShouldNotify(_FormScope oldWidget) =>
      !identical(oldWidget.form, form);
}

/// Groups [FormField]s so they can be validated, saved and reset together.
///
/// ```dart
/// final _formKey = GlobalKey<FormState>();
///
/// Form(
///   key: _formKey,
///   child: TextFormField(validator: (v) => v!.isEmpty ? 'Required' : null),
/// )
/// ...
/// if (_formKey.currentState!.validate()) _formKey.currentState!.save();
/// ```
///
/// The framework's own form model - fields declared in Dart with validators,
/// async checks, undo - is still here, as [FormModel].
class Form extends StatefulWidget {
  const Form({
    super.key,
    required this.child,
    this.canPop,
    this.onChanged,
    this.autovalidateMode,
  });

  final Widget child;

  /// Accepted for Flutter's signature and not consulted.
  final bool? canPop;

  /// Called when any field of the form changes.
  final VoidCallback? onChanged;

  /// The mode every field without one of its own follows.
  final AutovalidateMode? autovalidateMode;

  static FormState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FormScope>()?.form;

  static FormState of(BuildContext context) =>
      maybeOf(context) ??
      (throw StateError('Form.of() called with no Form above the context.'));

  @override
  FormState createState() => FormState();
}

class FormState extends State<Form> {
  /// The fields the last build drew. A field that left the tree has left the
  /// form with it.
  final Set<FormFieldState<dynamic>> _fields = {};

  /// Checks every field, shows each one's error, and answers whether all of
  /// them passed.
  bool validate() => _batch(() {
    var valid = true;
    for (final field in List.of(_fields)) {
      valid = field.validate() && valid;
    }
    return valid;
  });

  /// As [validate], answering the fields that failed.
  Set<FormFieldState<Object?>> validateGranularly() => _batch(
    () => {
      for (final field in List.of(_fields))
        if (!field.validate()) field,
    },
  );

  /// Hands every field's value to its `onSaved`.
  void save() {
    for (final field in List.of(_fields)) {
      field.save();
    }
  }

  /// Puts every field back to its initial value and clears the errors.
  void reset() => _batch(() {
    for (final field in List.of(_fields)) {
      field.reset();
    }
  });

  /// Runs [body], which may `setState` on every field, as one rebuild.
  T _batch<T>(T Function() body) {
    final owner = _owner;
    return owner == null ? body() : owner._batch(body);
  }

  void _fieldDidChange() => widget.onChanged?.call();

  @override
  Widget build(BuildContext context) {
    _fields.clear();
    return _FormScope(form: this, child: widget.child);
  }
}

/// One input of a [Form]: a value, a validator and the error it produced.
class FormField<T> extends StatefulWidget {
  const FormField({
    super.key,
    required this.builder,
    this.onSaved,
    this.forceErrorText,
    this.validator,
    this.initialValue,
    this.enabled = true,
    this.autovalidateMode,
  });

  final FormFieldBuilder<T> builder;
  final FormFieldSetter<T>? onSaved;

  /// An error shown whatever the validator says - one that came back from a
  /// server, say.
  final String? forceErrorText;
  final FormFieldValidator<T>? validator;
  final T? initialValue;
  final bool enabled;
  final AutovalidateMode? autovalidateMode;

  @override
  FormFieldState<T> createState() => FormFieldState<T>();
}

class FormFieldState<T> extends State<FormField<T>> {
  late T? _value = widget.initialValue;
  String? _errorText;
  bool _interacted = false;

  T? get value => _value;

  /// The error to show, or null.
  String? get errorText => widget.forceErrorText ?? _errorText;
  bool get hasError => errorText != null;
  bool get hasInteractedByUser => _interacted;

  /// Whether the validator passes, without showing its error.
  bool get isValid =>
      widget.forceErrorText == null && widget.validator?.call(_value) == null;

  /// Hands the value to `onSaved`.
  void save() => widget.onSaved?.call(value);

  /// Back to the initial value, with no error.
  void reset() {
    setState(() {
      _value = widget.initialValue;
      _interacted = false;
      _errorText = null;
    });
    Form.maybeOf(context)?._fieldDidChange();
  }

  /// Runs the validator, shows what it said, and answers whether it passed.
  bool validate() {
    setState(_validate);
    return !hasError;
  }

  void _validate() {
    // A forced error supplies the result without invoking the validator.
    _errorText = widget.forceErrorText == null
        ? widget.validator?.call(_value)
        : null;
  }

  /// The user changed the field to [value].
  void didChange(T? value) {
    setState(() {
      _value = value;
      _interacted = true;
    });
    Form.maybeOf(context)?._fieldDidChange();
  }

  /// Sets the value without telling anyone - for a subclass keeping the
  /// field in step with something else.
  void setValue(T? value) => _value = value;

  bool get _autovalidates {
    if (!widget.enabled) return false;
    final mode =
        widget.autovalidateMode ??
        Form.maybeOf(context)?.widget.autovalidateMode ??
        AutovalidateMode.disabled;
    return switch (mode) {
      AutovalidateMode.disabled => false,
      AutovalidateMode.always => true,
      AutovalidateMode.onUserInteraction ||
      AutovalidateMode.onUnfocus => _interacted,
    };
  }

  /// What a subclass draws; the base draws the widget's `builder`.
  Widget buildField(BuildContext context) => widget.builder(this);

  @override
  Widget build(BuildContext context) {
    if (_autovalidates) _validate();
    Form.maybeOf(context)?._fields.add(this);
    return _buildWithSemantics(context);
  }

  Widget _buildWithSemantics(BuildContext context) => _FieldSemantics(
    _validationResult,
    buildField(context),
  );

  String get _validationResult => hasError ? 'invalid' : 'valid';
}

class _FieldSemantics extends Widget {
  const _FieldSemantics(this.result, this.child);

  final String result;
  final Widget child;

  @override
  WidgetNode _render(_Owner owner) {
    return _withProps(_passOn(owner, this, child), {
      'validationResult': result,
    });
  }
}

Widget _noFieldBuilder(FormFieldState<dynamic> field) =>
    const SizedBox.shrink();

/// A [TextField] that is a [FormField]: Flutter's `TextFormField`.
///
/// Give it a [validator] and put it under a [Form]; `FormState.validate()`
/// then shows the error under the field. Without a [controller] it keeps its
/// own, seeded from [initialValue].
class TextFormField extends FormField<String> {
  const TextFormField({
    super.key,
    this.controller,
    this.inputFormatters,
    String? initialValue,
    this.focusNode,
    this.decoration = const InputDecoration(),
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.style,
    this.textAlign = TextAlign.start,
    this.autofocus = false,
    this.readOnly = false,
    this.obscureText = false,
    this.autofillHints = const <String>[],
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.enableInteractiveSelection,
    this.cursorColor,
    this.cursorWidth = 2.0,
    this.cursorHeight,
    this.cursorRadius,
    this.showCursor,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.onChanged,
    this.onTap,
    this.onEditingComplete,
    this.onFieldSubmitted,
    super.onSaved,
    super.validator,
    bool? enabled,
    super.autovalidateMode,
    super.forceErrorText,
  }) : assert(
         initialValue == null || controller == null,
         'Give a TextFormField an initialValue or a controller, not both.',
       ),
       super(
         builder: _noFieldBuilder,
         initialValue: initialValue,
         enabled: enabled ?? true,
       );

  final TextEditingController? controller;
  final List<TextInputFormatter>? inputFormatters;
  final FocusNode? focusNode;
  final InputDecoration? decoration;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final TextStyle? style;
  final TextAlign textAlign;
  final bool autofocus;
  final bool readOnly;
  final bool obscureText;
  final bool autocorrect;
  final bool enableSuggestions;

  /// Ordered platform hints. An empty list supplies no hints, null opts out.
  final Iterable<String>? autofillHints;

  /// Accepted and not carried, as on [TextField].
  final bool? enableInteractiveSelection;

  /// The caret's colour, as on [TextField].
  final Color? cursorColor;
  final double cursorWidth;
  final double? cursorHeight;
  final Radius? cursorRadius;
  final bool? showCursor;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final VoidCallback? onEditingComplete;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  FormFieldState<String> createState() => _TextFormFieldState();
}

// Carry validation text without opting a decoration: null field into the theme.
class _ErrorOnlyDecoration extends InputDecoration {
  const _ErrorOnlyDecoration({required super.errorText});
}

class _TextFormFieldState extends FormFieldState<String> {
  TextEditingController? _own;

  TextFormField get _field => widget as TextFormField;

  TextEditingController get _controller =>
      _field.controller ??
      (_own ??= TextEditingController(text: widget.initialValue));

  @override
  void initState() {
    final external = _field.controller;
    if (external != null) setValue(external.text);
    _controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(TextFormField oldWidget) {
    if (identical(oldWidget.controller, _field.controller)) return;
    (oldWidget.controller ?? _own)?.removeListener(_onControllerChanged);
    _controller.addListener(_onControllerChanged);
    setValue(_controller.text);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _own?.dispose();
  }

  /// The controller changed - typed into, or set by the app. Either way the
  /// field's value is the controller's text.
  void _onControllerChanged() {
    if (_controller.text != value) setValue(_controller.text);
  }

  @override
  void didChange(String? value) {
    setValue(value);
    _interacted = true;
    Form.maybeOf(context)?._fieldDidChange();
    // Manual validation keeps its last result until validate() or reset().
    // In automatic modes build() runs the validator on the updated value.
    if (_autovalidates) setState(() {});
  }

  @override
  void reset() {
    _controller.text = widget.initialValue ?? '';
    super.reset();
  }

  @override
  Widget buildField(BuildContext context) {
    final field = _field;
    final owner = _ownerOf(context);
    assert(_checkProperties(owner, field));
    final supportsCaret = owner.host.renderer is MaterialTextFieldHost;
    final decoration = field.decoration;
    return TextField(
      key: field.key is ValueKey ? field.key : null,
      controller: _controller,
      inputFormatters: field.inputFormatters,
      focusNode: field.focusNode,
      decoration: errorText == null
          ? decoration
          : decoration?.copyWith(errorText: errorText) ??
                _ErrorOnlyDecoration(errorText: errorText),
      keyboardType: field.keyboardType,
      textInputAction: field.textInputAction,
      textCapitalization: field.textCapitalization,
      style: field.style,
      textAlign: field.textAlign,
      readOnly: field.readOnly,
      autofocus: field.autofocus,
      obscureText: field.obscureText,
      autofillHints: field.autofillHints,
      autocorrect: field.autocorrect,
      enableSuggestions: field.enableSuggestions,
      maxLines: field.maxLines,
      minLines: field.minLines,
      maxLength: field.maxLength,
      cursorColor: field.cursorColor,
      enableInteractiveSelection: supportsCaret
          ? field.enableInteractiveSelection
          : null,
      showCursor: supportsCaret ? field.showCursor : null,
      cursorWidth: supportsCaret ? field.cursorWidth : 2.0,
      cursorHeight: supportsCaret ? field.cursorHeight : null,
      cursorRadius: supportsCaret ? field.cursorRadius : null,
      enabled: widget.enabled,
      onTap: field.onTap,
      onEditingComplete: field.onEditingComplete,
      onSubmitted: field.onFieldSubmitted,
      onChanged: (value) {
        didChange(value);
        field.onChanged?.call(value);
      },
    );
  }
}

// ---------------------------------------------------------------------------
// The framework's own form model, under names that leave `Form` and
// `FormField` to Flutter's widgets.
// ---------------------------------------------------------------------------

/// The framework's form model: fields declared in Dart, validated together,
/// with async validators, auto-save and undo. `Form` in
/// `package:dart_not_native/forms/form.dart`.
typedef FormModel = forms.Form;

/// One field of a [FormModel]. `FormField` in
/// `package:dart_not_native/forms/form.dart`.
typedef FormFieldModel = forms.FormField;

/// A [TextField] bound to a [FormFieldModel].
///
/// It shows the field's value, label, hint and validation error, reports edits
/// back with `setValue`, and validates on submit (and on blur by default). Give
/// a field a [ModelTextFormField] and the wiring is done - build a
/// [FormModel] with a `FormBuilder`, then:
///
/// ```dart
/// final form = (FormBuilder()..addEmailField(name: 'email')).build();
/// // ...
/// ModelTextFormField(field: form.getField('email')!)
/// ```
///
/// It rebuilds itself when a validator reports an error, so a submit that calls
/// `form.validate()` shows every field's error without the app rebuilding.
class ModelTextFormField extends StatefulWidget {
  const ModelTextFormField({
    super.key,
    required this.field,
    this.validateOnBlur = true,
    this.maxLines = 1,
    this.focusNode,
  });

  /// The field this input is bound to.
  final FormFieldModel field;

  /// Lets the form move the caret here - a failed submit sending the user to
  /// the first field that needs attention, say. See [FocusNode].
  final FocusNode? focusNode;

  /// Whether losing focus validates the field. A submit always validates.
  final bool validateOnBlur;

  final int maxLines;

  @override
  State<ModelTextFormField> createState() => _ModelTextFormFieldState();
}

class _ModelTextFormFieldState extends State<ModelTextFormField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.field.value,
  );
  StreamSubscription<forms.FieldChange>? _changeSub;
  StreamSubscription<String>? _errorSub;

  FormFieldModel get _field => widget.field;

  /// Which validation run is the current one: an edit while an earlier run is
  /// still in flight makes that run's answer stale, and a stale answer must
  /// not repaint the field.
  int _validation = 0;

  @override
  void initState() {
    // Rebuild when the field changes from elsewhere (an external setValue) or a
    // validator reports an error; the user's own typing already shows in the
    // native field, so that case is skipped to avoid a rebuild per keystroke.
    _changeSub = _field.onChange.listen((_) {
      if (mounted && _field.value != _controller.text) setState(() {});
    });
    _errorSub = _field.onError.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _changeSub?.cancel();
    _errorSub?.cancel();
  }

  Future<void> _validate() async {
    final run = ++_validation;
    await _field.validate();
    if (mounted && run == _validation) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Push an external value change (e.g. FormModel.reset) into the native
    // field. Set quietly: this is the build the change would ask for.
    if (_field.value != _controller.text) {
      _controller._value = TextEditingValue(text: _field.value);
      _controller._version++;
    }
    return TextField(
      key: ValueKey('field_${_field.name}'),
      controller: _controller,
      focusNode: widget.focusNode,
      obscureText: _field.obscured,
      maxLines: widget.maxLines,
      decoration: InputDecoration(
        labelText: _field.label,
        hintText: _field.hint,
        errorText: _field.errorMessage,
      ),
      onChanged: (value) {
        _field.markTouched();
        _field.setValue(value);
        // Once a field has shown an error, every edit re-checks it, so the
        // message goes as soon as the value is right instead of standing
        // until the next submit. A field that has never failed is not
        // validated on every keystroke - the first check is still the blur or
        // the submit, which is where someone expects to be told.
        if (_field.errorMessage != null) unawaited(_validate());
      },
      onSubmitted: (_) => _validate(),
      onBlur: widget.validateOnBlur ? _validate : null,
    );
  }
}

// ---------------------------------------------------------------------------
// Choosing: a dropdown, a date, a time.
// ---------------------------------------------------------------------------

/// One choice of a [DropdownButton]. Flutter displays the item widget.
/// Native menus and web selects use the text of [child].
class DropdownMenuItem<T> extends Widget {
  const DropdownMenuItem({
    super.key,
    this.onTap,
    this.value,
    this.enabled = true,
    this.alignment = AlignmentDirectional.centerStart,
    required this.child,
  });
  final VoidCallback? onTap;
  final T? value;
  final bool enabled;
  final AlignmentGeometry alignment;
  final Widget child;
  @override
  WidgetNode _render(_Owner owner) => _passOn(owner, this, child);
}

WidgetNode _dropdown<T>(
  _Owner owner, {
  required List<DropdownMenuItem<T>>? items,
  required T? value,
  required ValueChanged<T?>? onChanged,
  required bool outlined,
  bool expanded = false,
  Widget? icon,
  String? label,
  String? hint,
  String? error,
  String? validationResult,
  String? id,
}) {
  final choices = items ?? const [];
  final index = choices.indexWhere((item) => item.value == value);
  final node = UIBuilder.dropdown(
    items: [
      for (final item in choices) _plainText(item.child, owner) ?? '${item.value}',
    ],
    icon: icon == null ? null : _renderChild(owner, icon, 'icon'),
    itemChildren: choices.any((item) => item.child is! Text)
        ? _renderAll(choices, owner, tight: expanded)
        : const [],
    disabledIndices: [
      for (final (i, item) in choices.indexed)
        if (!item.enabled) i,
    ],
    selectedIndex: index < 0 ? null : index,
    onChanged: onChanged == null
        ? null
        : (chosen) {
            if (chosen < 0 || chosen >= choices.length) return;
            choices[chosen].onTap?.call();
            onChanged(choices[chosen].value);
          },
    label: label,
    hint: hint,
    error: error,
    enabled: onChanged != null && choices.isNotEmpty,
    outlined: outlined,
    id: id,
  );
  final field = validationResult == null
      ? node
      : _withProps(node, {'validationResult': validationResult});
  return expanded ? UIBuilder.box(expand: 'width', child: field) : field;
}

/// One of a list, chosen from the platform's own menu.
class DropdownButton<T> extends Widget {
  const DropdownButton({
    super.key,
    required this.items,
    this.value,
    this.hint,
    this.disabledHint,
    required this.onChanged,
    this.elevation = 8,
    this.style,
    this.underline,
    this.icon,
    this.isDense = false,
    this.isExpanded = false,
    this.dropdownColor,
    this.borderRadius,
    this.padding,
  });
  final List<DropdownMenuItem<T>>? items;
  final T? value;

  /// Shown while nothing is chosen; its text is what travels.
  final Widget? hint;
  final Widget? disabledHint;

  /// Null disables the menu.
  final ValueChanged<T?>? onChanged;

  /// Accepted and not carried: the menu is the platform's own.
  final int elevation;
  final TextStyle? style;
  final Widget? underline;
  final bool isDense;

  /// Replaces the Flutter dropdown arrow. Native menus and web selects
  /// use their platform indicators.
  final Widget? icon;

  /// Fills the width it is offered.
  final bool isExpanded;
  final Color? dropdownColor;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;

  @override
  WidgetNode _render(_Owner owner) {
    assert(_checkProperties(owner, this));
    return _dropdown<T>(
      owner,
      items: items,
      value: value,
      onChanged: onChanged,
      outlined: false,
      expanded: isExpanded,
      icon: icon,
      hint: _plainText(onChanged == null ? (disabledHint ?? hint) : hint, owner),
      id: _idOf(key),
    );
  }
}

/// A [DropdownButton] that is a [FormField], with a decoration like a text
/// field's.
class DropdownButtonFormField<T> extends FormField<T> {
  const DropdownButtonFormField({
    super.key,
    required this.items,
    T? initialValue,
    T? value,
    this.hint,
    this.disabledHint,
    required this.onChanged,
    this.decoration = const InputDecoration(),
    this.isExpanded = true,
    this.isDense = true,
    this.style,
    this.icon,
    this.dropdownColor,
    this.borderRadius,
    super.onSaved,
    super.validator,
    super.autovalidateMode,
    super.forceErrorText,
  }) : super(builder: _noFieldBuilder, initialValue: initialValue ?? value);

  final List<DropdownMenuItem<T>>? items;
  final Widget? hint;
  final Widget? disabledHint;
  final ValueChanged<T?>? onChanged;
  final InputDecoration decoration;
  final bool isExpanded;
  final bool isDense;
  final TextStyle? style;

  /// Replaces the Flutter dropdown arrow. Native menus and web selects
  /// use their platform indicators.
  final Widget? icon;
  final Color? dropdownColor;
  final BorderRadius? borderRadius;

  @override
  FormFieldState<T> createState() => _DropdownFormFieldState<T>();
}

class _DropdownFormFieldState<T> extends FormFieldState<T> {
  DropdownButtonFormField<T> get _field =>
      widget as DropdownButtonFormField<T>;

  @override
  void didUpdateWidget(DropdownButtonFormField<T> oldWidget) {
    // A parent that rebuilds with another value means it, as in Flutter.
    if (oldWidget.initialValue != widget.initialValue) {
      setValue(widget.initialValue);
    }
  }

  @override
  Widget _buildWithSemantics(BuildContext context) => _NodeWidget((owner) {
    final field = _field;
    final decoration = field.decoration;
    final changed = field.onChanged;
    return _dropdown<T>(
      owner,
      items: field.items,
      value: value,
      onChanged: changed == null
          ? null
          : (chosen) {
              didChange(chosen);
              changed(chosen);
            },
      outlined: true,
      expanded: field.isExpanded,
      icon: field.icon,
      label: decoration.labelText ?? _stringOf(decoration.label, owner),
      hint: decoration.hintText ?? _plainText(field.hint, owner),
      error: errorText ?? decoration.errorText,
      // Keep the result on the button inside the optional expansion box.
      validationResult: _validationResult,
      id: _idOf(field.key),
    );
  });
}

/// How a date picker opens. Accepted for Flutter's signature; the picker is
/// the platform's own and opens its own way.
enum DatePickerEntryMode { calendar, input, calendarOnly, inputOnly }

enum DatePickerMode { day, year }

enum TimePickerEntryMode { dial, input, dialOnly, inputOnly }

String _isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Shows the platform's date picker and answers the date chosen, or null when
/// it was closed without choosing.
///
/// [builder], [locale] and the entry modes are accepted for Flutter's
/// signature: the picker is not a widget this framework draws, so there is
/// nothing to wrap, and it speaks the device's language.
Future<DateTime?> showDatePicker({
  required BuildContext context,
  DateTime? initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  DateTime? currentDate,
  DatePickerEntryMode initialEntryMode = DatePickerEntryMode.calendar,
  String? helpText,
  String? cancelText,
  String? confirmText,
  Locale? locale,
  TransitionBuilder? builder,
  DatePickerMode initialDatePickerMode = DatePickerMode.day,
}) {
  final owner = _ownerOf(context);
  var initial = initialDate ?? currentDate ?? DateTime.now();
  if (initial.isBefore(firstDate)) initial = firstDate;
  if (initial.isAfter(lastDate)) initial = lastDate;
  late final _OverlayEntry entry;
  entry = _OverlayEntry(
    _OverlayKind.picker,
    (_) => _NodeWidget(
      (owner) => UIBuilder.datePicker(
        initial: _isoDate(initial),
        first: _isoDate(firstDate),
        last: _isoDate(lastDate),
        onPicked: (date) => owner._dismiss(entry, DateTime.tryParse(date)),
        onDismiss: () => owner._dismiss(entry, null),
        title: helpText,
        confirmLabel: confirmText,
        cancelLabel: cancelText,
        id: entry.id,
      ),
    ),
    scope: (context as _Context)._scope,
  );
  return owner.pushOverlay<DateTime>(entry);
}

/// Shows the platform's time picker and answers the time chosen, or null when
/// it was closed without choosing.
Future<TimeOfDay?> showTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  TransitionBuilder? builder,
  String? helpText,
  String? cancelText,
  String? confirmText,
  TimePickerEntryMode initialEntryMode = TimePickerEntryMode.dial,
}) {
  final owner = _ownerOf(context);
  late final _OverlayEntry entry;
  entry = _OverlayEntry(
    _OverlayKind.picker,
    (_) => _NodeWidget(
      (owner) => UIBuilder.timePicker(
        hour: initialTime.hour,
        minute: initialTime.minute,
        onPicked: (hour, minute) =>
            owner._dismiss(entry, TimeOfDay(hour: hour, minute: minute)),
        onDismiss: () => owner._dismiss(entry, null),
        title: helpText,
        confirmLabel: confirmText,
        cancelLabel: cancelText,
        id: entry.id,
      ),
    ),
    scope: (context as _Context)._scope,
  );
  return owner.pushOverlay<TimeOfDay>(entry);
}
