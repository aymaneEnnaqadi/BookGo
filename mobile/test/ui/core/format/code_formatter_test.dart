import 'package:bookgo/ui/core/format/code_formatter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _nbsp = '\u00A0';

void main() {
  TextEditingValue type(String text, [int? cursor]) =>
      const CodeFormatter().formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: cursor ?? text.length),
        ),
      );

  test('groups six digits by three and ignores the rest', () {
    expect(type('482').text, '482');
    expect(type('4829').text, '482${_nbsp}9');
    expect(type('482 915').text, '482${_nbsp}915');
    expect(type('Code : 48-29-15-77').text, '482${_nbsp}915');
    expect(type('').text, '');
  });

  test('the cursor stays after the same digit', () {
    expect(type('482915').selection.baseOffset, 7);
    expect(type('482915', 2).selection.baseOffset, 2);
    expect(type('482915', 4).selection.baseOffset, 5);
    // The first digit was deleted.
    expect(type('82${_nbsp}915', 0).selection.baseOffset, 0);
  });
}
