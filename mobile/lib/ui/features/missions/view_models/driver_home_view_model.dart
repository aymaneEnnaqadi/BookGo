import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/delivery_repository.dart';
import '../../../../data/repositories/driver_repository.dart';
import '../../../../domain/models/app_exception.dart';
import '../../../../domain/models/delivery.dart';
import '../../../core/forms/form_view_model.dart';

@immutable
class DriverHome {
  const DriverHome({required this.isAvailable, required this.ongoing});

  final bool isAvailable;

  /// Missions that the user accepted and has not finished.
  final List<MissionSummary> ongoing;
}

final driverHomeViewModelProvider =
    AsyncNotifierProvider.autoDispose<DriverHomeViewModel, DriverHome>(
      DriverHomeViewModel.new,
      // The user retries with the button.
      retry: (_, _) => null,
    );

/// L01, above the proposed missions.
class DriverHomeViewModel extends AsyncNotifier<DriverHome> {
  @override
  Future<DriverHome> build() async {
    ref.listen(deliveryChangesProvider, (_, _) => ref.invalidateSelf());
    var isAvailable = false;
    var ongoing = const <MissionSummary>[];
    await Future.wait([
      ref
          .read(driverRepositoryProvider)
          .getOwnProfile()
          .then((driver) => isAvailable = driver?.isAvailable ?? false),
      ref
          .read(deliveryRepositoryProvider)
          .getOngoing()
          .then((missions) => ongoing = missions),
    ]);
    return DriverHome(isAvailable: isAvailable, ongoing: ongoing);
  }

  void showAvailable({required bool isAvailable}) => state = AsyncData(
    DriverHome(isAvailable: isAvailable, ongoing: state.value?.ongoing ?? []),
  );
}

final availabilityViewModelProvider =
    NotifierProvider.autoDispose<AvailabilityViewModel, FormStatus>(
      AvailabilityViewModel.new,
    );

/// L01, switch « Disponible ».
class AvailabilityViewModel extends FormViewModel {
  Future<void> change({required bool isAvailable}) => submit(
    errors: const {},
    send: () async {
      final bool isKept;
      try {
        isKept = await ref
            .read(driverRepositoryProvider)
            .setAvailable(isAvailable: isAvailable);
      } on AppException catch (error) {
        if (error.code != AppException.networkCode) rethrow;
        throw const AppException(
          code: AppException.networkCode,
          message:
              "Votre disponibilité n'a pas changé. Vérifiez votre réseau, "
              'puis réessayez.',
        );
      }
      if (ref.mounted) {
        ref
            .read(driverHomeViewModelProvider.notifier)
            .showAvailable(isAvailable: isKept);
      }
    },
  );
}
