import 'package:flutter/services.dart';

/// Keeps a field's text to at most [max] Unicode code points (Dart runes):
/// an edit that would go past it is refused, keeping the text as it was.
/// Domain limits count code points, while a field's `maxLength` counts
/// grapheme clusters, so fields use this instead.
class CodePointLimit extends TextInputFormatter {
  /// Limits a field to [max] code points.
  const CodePointLimit(this.max);

  /// The most code points the field takes.
  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.text.runes.length <= max ? newValue : oldValue;
}
