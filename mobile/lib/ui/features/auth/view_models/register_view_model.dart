import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/account_repository.dart';
import '../../../../domain/models/app_exception.dart';
import '../../../../domain/use_cases/account_validation.dart';
import '../../../core/forms/form_view_model.dart';

final registerViewModelProvider =
    NotifierProvider.autoDispose<RegisterViewModel, FormStatus>(
      RegisterViewModel.new,
    );

/// S02.
class RegisterViewModel extends FormViewModel {
  /// Creates the account, then logs in. Returns true when the account exists,
  /// even if the login failed: the user can then log in from S01.
  Future<bool> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) => submit(
    errors: {
      'fullName': validateFullName(fullName),
      'email': validateEmail(email),
      'phone': validatePhone(phone),
      'password': validatePassword(password),
    },
    send: () async {
      final accounts = ref.read(accountRepositoryProvider);
      await accounts.register(
        fullName: fullName,
        email: email,
        phone: phone,
        password: password,
      );
      try {
        await accounts.login(email: email, password: password);
      } on AppException {
        // Sending the form again would answer that the email is already used.
      }
    },
  );
}
