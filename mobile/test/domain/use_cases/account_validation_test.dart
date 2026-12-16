import 'package:bookgo/domain/use_cases/account_validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accepts what the server accepts', () {
    expect(validateFullName(' Salma Bennani '), isNull);
    expect(validateEmail(' Salma@Example.com '), isNull);
    expect(validatePhone('06 61-23.45 67'), isNull);
    expect(validatePhone('+212661234567'), isNull);
    expect(validatePassword('motdepasse'), isNull);
  });

  test('refuses what the server refuses', () {
    expect(validateFullName('  '), isNotNull);
    expect(validateFullName('a' * 121), isNotNull);
    for (final email in ['', 'salma', 'salma@example', 'a b@example.com']) {
      expect(validateEmail(email), isNotNull, reason: email);
    }
    for (final phone in ['', '0661', 'abcdefghij', '+2126612345678901']) {
      expect(validatePhone(phone), isNotNull, reason: phone);
    }
    // The last one has 40 characters but 80 bytes.
    for (final password in ['', 'court', '        ', 'a' * 73, 'é' * 40]) {
      expect(validatePassword(password), isNotNull, reason: password);
    }
  });
}
