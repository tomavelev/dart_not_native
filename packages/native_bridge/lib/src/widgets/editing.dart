part of '../../widgets.dart';

/// Offsets in field events are UTF-16 code units, as in Dart strings.
class TextRange {
  const TextRange({required this.start, required this.end});
  const TextRange.collapsed(int offset) : start = offset, end = offset;
  static const empty = TextRange.collapsed(-1);
  final int start, end;
  bool get isCollapsed => start == end;
  bool get isValid => start >= 0 && end >= 0;
  bool get isNormalized => start <= end;
  String textBefore(String text) => text.substring(0, start);
  String textInside(String text) => text.substring(start, end);
  String textAfter(String text) => text.substring(end);
  @override
  bool operator ==(Object other) =>
      other is TextRange &&
      runtimeType == other.runtimeType &&
      start == other.start &&
      end == other.end;
  @override
  int get hashCode => Object.hash(start, end);
}

class TextSelection extends TextRange {
  const TextSelection({required this.baseOffset, required this.extentOffset})
    : super(
        start: baseOffset < extentOffset ? baseOffset : extentOffset,
        end: baseOffset < extentOffset ? extentOffset : baseOffset,
      );
  const TextSelection.collapsed({required int offset})
    : baseOffset = offset,
      extentOffset = offset,
      super.collapsed(offset);
  final int baseOffset, extentOffset;
  TextSelection copyWith({int? baseOffset, int? extentOffset}) => TextSelection(
    baseOffset: baseOffset ?? this.baseOffset,
    extentOffset: extentOffset ?? this.extentOffset,
  );
  @override
  bool operator ==(Object other) =>
      other is TextSelection &&
      baseOffset == other.baseOffset &&
      extentOffset == other.extentOffset;
  @override
  int get hashCode => Object.hash(baseOffset, extentOffset);
}

class TextEditingValue {
  const TextEditingValue({
    this.text = '',
    this.selection = const TextSelection.collapsed(offset: -1),
    this.composing = TextRange.empty,
  });
  static const empty = TextEditingValue();
  final String text;
  final TextSelection selection;
  final TextRange composing;
  bool get isComposingRangeValid =>
      composing.isValid &&
      composing.isNormalized &&
      composing.end <= text.length;
  TextEditingValue copyWith({
    String? text,
    TextSelection? selection,
    TextRange? composing,
  }) => TextEditingValue(
    text: text ?? this.text,
    selection: selection ?? this.selection,
    composing: composing ?? this.composing,
  );
  @override
  bool operator ==(Object other) =>
      other is TextEditingValue &&
      text == other.text &&
      selection == other.selection &&
      composing == other.composing;
  @override
  int get hashCode => Object.hash(text, selection, composing);

  factory TextEditingValue._event(Map<String, dynamic> data) {
    final text = data['value'] as String? ?? '';
    int offset(String key, int fallback) =>
        (data[key] as num?)?.toInt().clamp(0, text.length) ?? fallback;
    final start = offset('composingStart', -1);
    final end = offset('composingEnd', -1);
    return TextEditingValue(
      text: text,
      selection: TextSelection(
        baseOffset: offset('selectionBase', text.length),
        extentOffset: offset('selectionExtent', text.length),
      ),
      composing: start >= 0 && end > start
          ? TextRange(start: start, end: end)
          : TextRange.empty,
    );
  }
}

/// Each formatter sees the original old value and the previous formatter's result.
abstract class TextInputFormatter {
  const TextInputFormatter();
  const factory TextInputFormatter.withFunction(
    TextEditingValue Function(TextEditingValue, TextEditingValue)
    formatFunction,
  ) = _FunctionFormatter;
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  );
}

class _FunctionFormatter extends TextInputFormatter {
  const _FunctionFormatter(this.format);
  final TextEditingValue Function(TextEditingValue, TextEditingValue) format;
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => format(oldValue, newValue);
}

class FilteringTextInputFormatter extends TextInputFormatter {
  FilteringTextInputFormatter(
    this.filterPattern, {
    required this.allow,
    this.replacementString = '',
  });
  FilteringTextInputFormatter.allow(
    Pattern pattern, {
    String replacementString = '',
  }) : this(pattern, allow: true, replacementString: replacementString);
  FilteringTextInputFormatter.deny(
    Pattern pattern, {
    String replacementString = '',
  }) : this(pattern, allow: false, replacementString: replacementString);
  static final digitsOnly = FilteringTextInputFormatter.allow(RegExp('[0-9]'));
  static final singleLineFormatter = FilteringTextInputFormatter.deny(
    RegExp(r'[\r\n]'),
  );
  final Pattern filterPattern;
  final bool allow;
  final String replacementString;
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    final output = StringBuffer();
    var base = newValue.selection.baseOffset;
    var extent = newValue.selection.extentOffset;
    void append(int start, int end, bool replace) {
      if (start == end) return;
      if (!replace) {
        output.write(text.substring(start, end));
        return;
      }
      int delta(int offset) => offset <= start
          ? 0
          : replacementString.length - (math.min(offset, end) - start);
      base += delta(newValue.selection.baseOffset);
      extent += delta(newValue.selection.extentOffset);
      output.write(replacementString);
    }

    var cursor = 0;
    for (final match in filterPattern.allMatches(text)) {
      append(cursor, match.start, allow);
      append(match.start, match.end, !allow);
      cursor = match.end;
    }
    append(cursor, text.length, allow);
    return TextEditingValue(
      text: output.toString(),
      selection: TextSelection(baseOffset: base, extentOffset: extent),
    );
  }
}
