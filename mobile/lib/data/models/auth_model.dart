import 'user_model.dart';

/// `AuthDto` of `docs/API-CONTRACTS.md`.
class AuthModel {
  const AuthModel({required this.accessToken, required this.user});

  factory AuthModel.fromJson(Map<String, dynamic> json) => AuthModel(
    accessToken: json['accessToken'] as String,
    user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
  );

  final String accessToken;
  final UserModel user;
}
