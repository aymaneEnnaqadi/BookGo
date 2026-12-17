import 'package:bookgo/data/models/driver_model.dart';
import 'package:bookgo/data/services/driver_api.dart';
import 'package:bookgo/domain/models/app_exception.dart';

const pendingDriver = DriverModel(
  vehicleType: 'MOTORCYCLE',
  applicationStatus: 'PENDING',
);

const approvedDriver = DriverModel(
  vehicleType: 'MOTORCYCLE',
  applicationStatus: 'APPROVED',
);

const availableDriver = DriverModel(
  vehicleType: 'MOTORCYCLE',
  applicationStatus: 'APPROVED',
  available: true,
);

const rejectedDriver = DriverModel(
  vehicleType: 'MOTORCYCLE',
  applicationStatus: 'REJECTED',
  rejectionReason:
      'Votre numéro de téléphone ne répond pas. Corrigez-le dans votre '
      'profil, puis refaites votre candidature.',
);

/// Answers like User Service to a member whose application is [driver].
class FakeDriverApi implements DriverApi {
  FakeDriverApi([this.driver]);

  /// Null when the member never applied.
  DriverModel? driver;

  /// Method names and values received, in order.
  final calls = <String>[];

  Future<void> Function() beforeGet = () async {};
  Future<void> Function() beforeApply = () async {};
  Future<void> Function() beforeSetAvailable = () async {};

  @override
  Future<DriverModel> getOwnProfile() async {
    calls.add('getOwnProfile');
    await beforeGet();
    return driver ??
        (throw const AppException(
          code: AppException.notFoundCode,
          message: "Vous n'avez pas encore de candidature.",
        ));
  }

  @override
  Future<DriverModel> apply({required String vehicleType}) async {
    calls.add('apply $vehicleType');
    await beforeApply();
    if (driver != null && driver!.applicationStatus != 'REJECTED') {
      throw const AppException(
        code: 'DRIVER_APPLICATION_EXISTS',
        message: 'Votre candidature est déjà envoyée.',
      );
    }
    return driver = DriverModel(
      vehicleType: vehicleType,
      applicationStatus: 'PENDING',
    );
  }

  @override
  Future<DriverModel> setAvailable({required bool isAvailable}) async {
    calls.add('setAvailable $isAvailable');
    await beforeSetAvailable();
    return driver = isAvailable ? availableDriver : approvedDriver;
  }
}
