import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/account_repository.dart';
import '../../../../data/repositories/session_repository.dart';
import '../../../../domain/models/session.dart';
import '../../../core/forms/form_view_model.dart';

final loginViewModelProvider =
    NotifierProvider.autoDispose<LoginViewModel, FormStatus>(
      LoginViewModel.new,
    );

/// S01. A successful login changes the session, and the router leaves the
/// screen.
class LoginViewModel extends FormViewModel {
  Session get _session => ref.read(sessionRepositoryProvider);

  bool get isSessionExpired => _session.status == SessionStatus.expired;

  String get lastEmail => _session.email;

  Future<bool> login({required String email, required String password}) =>
      submit(
        errors: {
          'email': email.trim().isEmpty
              ? 'Saisissez votre adresse email.'
              : null,
          'password': password.isEmpty ? 'Saisissez votre mot de passe.' : null,
        },
        send: () => ref
            .read(accountRepositoryProvider)
            .login(email: email, password: password),
      );
}
