enum VehicleType {
  motorcycle('MOTORCYCLE', 'Moto ou scooter'),
  car('CAR', 'Voiture');

  const VehicleType(this.code, this.label);

  final String code;
  final String label;
}

enum ApplicationStatus {
  pending('PENDING', 'En attente de validation'),
  approved('APPROVED', 'Livreur approuvé'),
  rejected('REJECTED', 'Candidature refusée');

  const ApplicationStatus(this.code, this.label);

  final String code;
  final String label;
}

/// The driver application of the user, and its answer.
class DriverProfile {
  const DriverProfile({
    required this.vehicleType,
    required this.status,
    required this.rejectionReason,
  });

  final VehicleType vehicleType;
  final ApplicationStatus status;

  /// Null unless an administrator gave one.
  final String? rejectionReason;
}
