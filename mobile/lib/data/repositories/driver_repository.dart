import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/app_exception.dart';
import '../../domain/models/driver_profile.dart';
import '../services/driver_api.dart';

final driverRepositoryProvider = Provider<DriverRepository>(
  (ref) => DriverRepository(ref.watch(driverApiProvider)),
);

/// The user's own driver profile. Every method throws an `AppException` on
/// failure.
class DriverRepository {
  const DriverRepository(this._api);

  final DriverApi _api;

  /// Null when the user never applied.
  Future<DriverProfile?> getOwnProfile() async {
    try {
      return (await _api.getOwnProfile()).toDomain();
    } on AppException catch (error) {
      if (error.code == AppException.notFoundCode) return null;
      rethrow;
    }
  }

  /// Applies, or applies again after a refusal.
  Future<DriverProfile> apply(VehicleType vehicleType) async {
    try {
      return (await _api.apply(vehicleType: vehicleType.code)).toDomain();
    } on AppException catch (error) {
      // Sent from another device, or the answer to the first try was lost.
      if (error.code != 'DRIVER_APPLICATION_EXISTS') rethrow;
      return (await _api.getOwnProfile()).toDomain();
    }
  }

  /// Starts or stops receiving missions. Returns what the server kept.
  Future<bool> setAvailable({required bool isAvailable}) async =>
      (await _api.setAvailable(isAvailable: isAvailable)).available;
}
