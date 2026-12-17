enum UserRole {
  member,
  driver,
  admin;

  /// Reads the role names of the API. Unknown names are ignored.
  static Set<UserRole> parse(List<Object?> names) => {
    for (final role in values)
      if (names.contains(role.name.toUpperCase())) role,
  };
}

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
