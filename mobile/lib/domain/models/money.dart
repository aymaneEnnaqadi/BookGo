/// Amount in Moroccan dirhams, kept in centimes to add without rounding.
extension type const Money(int centimes) {
  /// Reads the format of the API: `"15.00"`.
  factory Money.parse(String amount) {
    final [dirhams, ...decimals] = amount.split('.');
    final centimes = decimals.isEmpty ? '' : decimals.single;
    return Money(
      int.parse(dirhams) * 100 + int.parse(centimes.padRight(2, '0')),
    );
  }

  static const zero = Money(0);
  static const oneDirham = Money(100);

  Money operator +(Money other) => Money(centimes + other.centimes);

  /// Never below zero.
  Money operator -(Money other) =>
      centimes > other.centimes ? Money(centimes - other.centimes) : zero;

  /// Format of the API.
  String toApi() => _write('.');

  /// For example « 15,00 MAD », never cut between two lines.
  String get label => '${_write(',')} MAD';

  String _write(String separator) =>
      '${centimes ~/ 100}$separator${'${centimes % 100}'.padLeft(2, '0')}';
}
