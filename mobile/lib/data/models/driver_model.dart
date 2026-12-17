import '../../domain/models/driver_profile.dart';

/// `DriverDto` of `docs/API-CONTRACTS.md`.
class DriverModel {
  const DriverModel({
    required this.vehicleType,
    required this.applicationStatus,
    this.available = false,
    this.rejectionReason,
  });

  factory DriverModel.fromJson(Map<String, dynamic> json) => DriverModel(
    vehicleType: json['vehicleType'] as String,
    applicationStatus: json['applicationStatus'] as String,
    available: json['available'] as bool,
    rejectionReason: json['rejectionReason'] as String?,
  );

  final String vehicleType;
  final String applicationStatus;
  final bool available;
  final String? rejectionReason;

  DriverProfile toDomain() => DriverProfile(
    vehicleType: VehicleType.values.firstWhere(
      (value) => value.code == vehicleType,
    ),
    status: ApplicationStatus.values.firstWhere(
      (value) => value.code == applicationStatus,
    ),
    isAvailable: available,
    rejectionReason: rejectionReason,
  );
}
