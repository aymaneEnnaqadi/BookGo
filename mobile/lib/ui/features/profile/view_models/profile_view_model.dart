import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/account_repository.dart';
import '../../../../data/repositories/session_repository.dart';
import '../../../../domain/models/user.dart';

final profileViewModelProvider =
    AsyncNotifierProvider.autoDispose<ProfileViewModel, User>(
      ProfileViewModel.new,
      // The user retries with the button.
      retry: (_, _) => null,
    );

/// S03. Also read by the edit screen, which opens above the profile.
class ProfileViewModel extends AsyncNotifier<User> {
  @override
  Future<User> build() => ref.read(accountRepositoryProvider).getProfile();

  /// The token opens the driver space.
  bool get isDriver => ref.read(sessionRepositoryProvider).isDriver;

  void reload() => ref.invalidateSelf();

  /// Shows the profile that was just saved, without loading it again.
  void show(User user) => state = AsyncData(user);

  Future<void> logout() => ref.read(accountRepositoryProvider).logout();
}
