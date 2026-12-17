import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/driver_repository.dart';
import '../../../../domain/models/driver_profile.dart';
import '../../../core/forms/form_view_model.dart';
import 'driver_application_view_model.dart';

final driverFormViewModelProvider =
    NotifierProvider.autoDispose<DriverFormViewModel, FormStatus>(
      DriverFormViewModel.new,
    );

/// M09, application form.
class DriverFormViewModel extends FormViewModel {
  /// Name of the field in the API.
  static const vehicle = 'vehicleType';

  Future<bool> apply(VehicleType? vehicleType) => submit(
    errors: {
      vehicle: vehicleType == null
          ? 'Choisissez votre moyen de transport.'
          : null,
    },
    send: () async {
      final profile = await ref
          .read(driverRepositoryProvider)
          .apply(vehicleType!);
      if (ref.mounted) {
        ref.read(driverApplicationViewModelProvider.notifier).show(profile);
      }
    },
  );
}
