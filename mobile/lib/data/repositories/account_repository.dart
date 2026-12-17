import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/user.dart';
import '../services/account_api.dart';
import 'session_repository.dart';

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(
    ref.watch(accountApiProvider),
    ref.read(sessionRepositoryProvider.notifier),
  ),
);

/// The user's own account. Every method throws an `AppException` on failure.
class AccountRepository {
  const AccountRepository(this._api, this._session);

  final AccountApi _api;
  final SessionRepository _session;

  Future<void> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) => _api.register(
    fullName: fullName,
    email: email,
    phone: phone,
    password: password,
  );

  Future<void> login({required String email, required String password}) async {
    final auth = await _api.login(email: email, password: password);
    await _session.start(token: auth.accessToken, email: auth.user.email);
  }

  Future<void> logout() => _session.end();

  /// Leads to the login, which gives a token with the current roles.
  Future<void> reconnect() => _session.end(keepEmail: true);

  Future<User> getProfile() async => (await _api.getProfile()).toDomain();

  Future<User> updateProfile({
    required String fullName,
    required String email,
    required String phone,
  }) async {
    final user = await _api.updateProfile(
      fullName: fullName,
      email: email,
      phone: phone,
    );
    await _session.changeEmail(user.email);
    return user.toDomain();
  }
}
