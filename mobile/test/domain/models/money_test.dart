import 'package:bookgo/domain/models/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps the amounts of the API exactly', () {
    for (final amount in ['0.00', '10.00', '12.05', '99999999.99']) {
      expect(Money.parse(amount).toApi(), amount);
    }
    expect(Money.parse('10').toApi(), '10.00');
    expect(Money.parse('10.5').toApi(), '10.50');
  });

  test('is written in French', () {
    expect(Money.parse('15.00').label, '15,00 MAD');
    expect(Money.parse('0.05').label, '0,05 MAD');
  });

  test('never goes below zero', () {
    expect(Money.oneDirham - Money.oneDirham, Money.zero);
    expect(Money.zero - Money.oneDirham, Money.zero);
    expect(Money.parse('0.10') + Money.parse('0.20'), Money.parse('0.30'));
  });
}
