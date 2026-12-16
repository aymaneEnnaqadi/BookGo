import '../../domain/models/user.dart';

/// `UserDto` of `docs/API-CONTRACTS.md`.
class UserModel {
  const UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.roles,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id'] as String,
    fullName: json['fullName'] as String,
    email: json['email'] as String,
    phone: json['phone'] as String,
    roles: (json['roles'] as List).cast<String>(),
  );

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final List<String> roles;

  User toDomain() => User(
    id: id,
    fullName: fullName,
    email: email,
    phone: phone,
    roles: {
      for (final role in UserRole.values)
        if (roles.contains(role.name.toUpperCase())) role,
    },
  );
}
