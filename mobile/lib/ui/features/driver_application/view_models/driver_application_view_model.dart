import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/account_repository.dart';
import '../../../../data/repositories/driver_repository.dart';
import '../../../../domain/models/driver_profile.dart';

final driverApplicationViewModelProvider =
    AsyncNotifierProvider.autoDispose<
      DriverApplicationViewModel,
      DriverProfile?
    >(
      DriverApplicationViewModel.new,
      // The user retries with the button.
      retry: (_, _) => null,
    );

/// M09, answer to the application. Null when the user never applied.
class DriverApplicationViewModel extends AsyncNotifier<DriverProfile?> {
  @override
  Future<DriverProfile?> build() =>
      ref.read(driverRepositoryProvider).getOwnProfile();

  /// Completes when the application is there, or has failed.
  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } on Exception {
      // The screen shows the error of the state.
    }
  }

  /// Shows the application that was just sent, without loading it again.
  void show(DriverProfile profile) => state = AsyncData(profile);

  /// Only a new token carries the DRIVER role.
  Future<void> reconnect() => ref.read(accountRepositoryProvider).reconnect();
}
