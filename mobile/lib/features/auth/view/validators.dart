import 'dart:convert';

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
      ? null
      : 'Entrez un e-mail valide';
}

String? validateNewPassword(String? value) {
  final password = value ?? '';
  if (password.length < 8) return '8 caractères minimum';
  // bcrypt limit, also enforced by the API
  if (utf8.encode(password).length > 72) return 'Mot de passe trop long';
  return null;
}
