import 'user.dart';

enum SessionStatus {
  signedOut,

  /// The server refused the token: the user must log in again.
  expired,
  signedIn,
}

class Session {
  const Session(
    this.status, {
    this.email = '',
    this.userId,
    this.roles = const {},
  });

  final SessionStatus status;

  /// Last email used, to fill the login form. Empty after a voluntary logout.
  final String email;

  /// Null when nobody is logged in.
  final String? userId;

  /// Roles of the token. A role given later needs a new login.
  final Set<UserRole> roles;

  bool get isDriver => roles.contains(UserRole.driver);

  bool get isSignedIn => status == SessionStatus.signedIn;
}
