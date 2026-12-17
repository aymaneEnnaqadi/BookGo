import 'package:bookgo/domain/use_cases/delivery_validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a code has six digits, also with a zero first', () {
    expect(validateCode('012345'), isNull);
    for (final code in ['', '12345', '1234567', '12a456']) {
      expect(validateCode(code), 'Le code doit avoir six chiffres.');
    }
  });

  test('a failure needs a reason of 500 characters at most', () {
    expect(validateFailureReason('  '), 'Le motif est obligatoire.');
    expect(validateFailureReason(' ${'a' * 500} '), isNull);
    expect(
      validateFailureReason('a' * 501),
      'Le motif ne doit pas dépasser 500 caractères.',
    );
  });
}
