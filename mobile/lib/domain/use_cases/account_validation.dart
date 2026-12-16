import 'dart:convert';

/// Input rules of `docs/API-CONTRACTS.md` section 2.2, checked before sending.
/// The server checks them again. Each function returns the error, or null.

String? validateFullName(String value) {
  final name = value.trim();
  if (name.isEmpty) return 'Le nom est obligatoire.';
  if (name.length > 120) {
    return 'Le nom ne doit pas dépasser 120 caractères.';
  }
  return null;
}

String? validateEmail(String value) {
  final email = value.trim();
  if (email.isEmpty) return "L'adresse email est obligatoire.";
  if (email.length > 254) return "L'adresse email est trop longue.";
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s.]+$').hasMatch(email)) {
    return "L'adresse email est invalide.";
  }
  return null;
}

String? validatePhone(String value) {
  final phone = value.replaceAll(RegExp(r'[\s.-]'), '');
  if (phone.isEmpty) return 'Le numéro de téléphone est obligatoire.';
  if (!RegExp(r'^\+?[0-9]{9,15}$').hasMatch(phone)) {
    return 'Le numéro de téléphone est invalide.';
  }
  return null;
}

String? validatePassword(String value) {
  if (value.isEmpty) return 'Le mot de passe est obligatoire.';
  if (value.trim().length < 8 || utf8.encode(value).length > 72) {
    return 'Le mot de passe doit contenir entre 8 et 72 caractères.';
  }
  return null;
}
