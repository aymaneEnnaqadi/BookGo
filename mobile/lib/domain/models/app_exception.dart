/// Error shown to the user. [message] is in French.
class AppException implements Exception {
  const AppException({
    required this.code,
    required this.message,
    this.fieldErrors = const {},
  });

  /// The request never got a usable answer (no network, timeout).
  static const networkCode = 'NETWORK_ERROR';

  /// The server answered without the agreed error body.
  static const unknownCode = 'UNKNOWN_ERROR';

  /// The resource does not exist, or the user cannot see it.
  static const notFoundCode = 'NOT_FOUND';

  final String code;
  final String message;

  /// Field name to message.
  final Map<String, String> fieldErrors;

  @override
  String toString() => 'AppException($code)';
}
