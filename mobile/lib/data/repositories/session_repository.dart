import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/session.dart';
import '../services/token_storage.dart';

final sessionRepositoryProvider = NotifierProvider<SessionRepository, Session>(
  SessionRepository.new,
);

/// Says whether somebody is logged in. The router follows it.
class SessionRepository extends Notifier<Session> {
  TokenStorage get _storage => ref.read(tokenStorageProvider);

  @override
  Session build() => const Session(SessionStatus.signedOut);

  /// Reads the saved session. Called once, before the first screen.
  Future<void> restore() async {
    try {
      final token = await _storage.read();
      state = Session(
        token == null ? SessionStatus.signedOut : SessionStatus.signedIn,
        email: await _storage.readEmail() ?? '',
      );
    } on Exception {
      // The saved values cannot be decrypted any more, for example after the
      // phone was restored from a backup. The user logs in again.
      state = const Session(SessionStatus.signedOut);
    }
  }

  Future<void> start({required String token, required String email}) async {
    await _storage.save(token);
    await _storage.saveEmail(email);
    state = Session(SessionStatus.signedIn, email: email);
  }

  Future<void> changeEmail(String email) async {
    await _storage.saveEmail(email);
    state = Session(state.status, email: email);
  }

  /// The server refused [token]. A late answer to an old token is ignored.
  Future<void> expire(String token) async {
    if (await _storage.read() != token) return;
    await _storage.clear();
    state = Session(SessionStatus.expired, email: state.email);
  }

  Future<void> end() async {
    await _storage.clear();
    await _storage.clearEmail();
    state = const Session(SessionStatus.signedOut);
  }
}
