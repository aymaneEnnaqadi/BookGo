import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/account_repository.dart';
import '../../../../domain/use_cases/account_validation.dart';
import '../../../core/forms/form_view_model.dart';
import 'profile_view_model.dart';

final editProfileViewModelProvider =
    NotifierProvider.autoDispose<EditProfileViewModel, FormStatus>(
      EditProfileViewModel.new,
    );

/// S03, edit form.
class EditProfileViewModel extends FormViewModel {
  Future<bool> save({
    required String fullName,
    required String email,
    required String phone,
  }) => submit(
    errors: {
      'fullName': validateFullName(fullName),
      'email': validateEmail(email),
      'phone': validatePhone(phone),
    },
    send: () async {
      final user = await ref
          .read(accountRepositoryProvider)
          .updateProfile(fullName: fullName, email: email, phone: phone);
      if (ref.mounted) ref.read(profileViewModelProvider.notifier).show(user);
    },
  );
}
