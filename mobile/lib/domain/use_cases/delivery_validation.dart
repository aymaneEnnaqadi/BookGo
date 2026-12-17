/// Rules of `docs/API-CONTRACTS.md`, checked before sending.
String? validateCode(String code) => RegExp(r'^[0-9]{6}$').hasMatch(code)
    ? null
    : 'Le code doit avoir six chiffres.';

String? validateFailureReason(String value) {
  final reason = value.trim();
  if (reason.isEmpty) return 'Le motif est obligatoire.';
  if (reason.length > 500) {
    return 'Le motif ne doit pas dépasser 500 caractères.';
  }
  return null;
}
