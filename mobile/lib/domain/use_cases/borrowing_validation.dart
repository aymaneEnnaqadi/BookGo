/// Rules of `docs/API-CONTRACTS.md`, checked before sending.
String? validatePickupAddress(String value) =>
    _validateAddress(value, missing: "L'adresse de collecte est obligatoire.");

/// The server finds the city at the end of the address.
String? validateBorrowerAddress(String value) =>
    _validateAddress(value, missing: 'Indiquez votre adresse, avec la ville.');

String? _validateAddress(String value, {required String missing}) {
  final address = value.trim();
  if (address.isEmpty) return missing;
  if (address.length > 300) {
    return "L'adresse ne doit pas dépasser 300 caractères.";
  }
  return null;
}
