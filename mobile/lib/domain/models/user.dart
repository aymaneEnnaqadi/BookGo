enum UserRole { member, driver, admin }

class User {
  const User({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.roles,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final Set<UserRole> roles;
}
