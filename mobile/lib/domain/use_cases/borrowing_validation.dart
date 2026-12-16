/// Rule of `docs/API-CONTRACTS.md`, checked before sending.
String? validatePickupAddress(String value) {
  final address = value.trim();
  if (address.isEmpty) return "L'adresse de collecte est obligatoire.";
  if (address.length > 300) {
    return "L'adresse ne doit pas dépasser 300 caractères.";
  }
  return null;
}
