import 'dart:math';

import 'package:flutter/services.dart';

/// Six digits in two groups, as the member reads them: « 417 905 ».
String formatCode(String digits) => digits.length <= 3
    ? digits
    : '${digits.substring(0, 3)}\u00A0${digits.substring(3)}';

/// Writes the space of [formatCode] while the user types.
class CodeFormatter extends TextInputFormatter {
  const CodeFormatter();

  static const _length = 6;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = _digits(newValue.text);
    final text = formatCode(digits.substring(0, min(digits.length, _length)));
    // The cursor stays after the same digit.
    final cursor = newValue.selection.isValid
        ? _digits(newValue.text.substring(0, newValue.selection.end)).length
        : digits.length;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: min(cursor > 3 ? cursor + 1 : cursor, text.length),
      ),
    );
  }

  static String _digits(String text) => text.replaceAll(RegExp('[^0-9]'), '');
}
