import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/session.dart';
import '../../domain/models/user.dart';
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
      final email = await _storage.readEmail() ?? '';
      state = token == null
          ? Session(SessionStatus.signedOut, email: email)
          : _open(token, email);
    } on Exception {
      // The saved values cannot be decrypted any more, for example after the
      // phone was restored from a backup. The user logs in again.
      state = const Session(SessionStatus.signedOut);
    }
  }

  Future<void> start({required String token, required String email}) async {
    await _storage.save(token);
    await _storage.saveEmail(email);
    state = _open(token, email);
  }

  Future<void> changeEmail(String email) async {
    await _storage.saveEmail(email);
    state = Session(
      state.status,
      email: email,
      userId: state.userId,
      roles: state.roles,
    );
  }

  /// The server refused [token]. A late answer to an old token is ignored.
  Future<void> expire(String token) async {
    if (await _storage.read() != token) return;
    await _storage.clear();
    state = Session(SessionStatus.expired, email: state.email);
  }

  /// [keepEmail] fills the login form, when the user comes back right away.
  Future<void> end({bool keepEmail = false}) async {
    await _storage.clear();
    if (!keepEmail) await _storage.clearEmail();
    state = Session(
      SessionStatus.signedOut,
      email: keepEmail ? state.email : '',
    );
  }

  /// Reads the `sub` and `roles` claims of the JWT. Only the server checks the
  /// signature: here they only decide what the screens show.
  static Session _open(String token, String email) {
    final claims = _claimsOf(token);
    final userId = claims['sub'];
    final roles = claims['roles'];
    return Session(
      SessionStatus.signedIn,
      email: email,
      userId: userId is String ? userId : null,
      roles: roles is List ? UserRole.parse(roles) : const {},
    );
  }

  static Map<Object?, Object?> _claimsOf(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return const {};
    try {
      final claims = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      return claims is Map ? claims : const {};
    } on FormatException {
      return const {};
    }
  }
}
