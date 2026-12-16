import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => const TokenStorage(FlutterSecureStorage()),
);

/// Keeps the session on the device: the token, and the email that fills the
/// login form again when the token expires.
class TokenStorage {
  const TokenStorage(this._storage);

  static const _accessTokenKey = 'access_token';
  static const _emailKey = 'email';

  final FlutterSecureStorage _storage;

  Future<String?> read() => _storage.read(key: _accessTokenKey);

  Future<void> save(String token) =>
      _storage.write(key: _accessTokenKey, value: token);

  Future<void> clear() => _storage.delete(key: _accessTokenKey);

  Future<String?> readEmail() => _storage.read(key: _emailKey);

  Future<void> saveEmail(String email) =>
      _storage.write(key: _emailKey, value: email);

  Future<void> clearEmail() => _storage.delete(key: _emailKey);
}
