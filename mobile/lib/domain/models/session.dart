enum SessionStatus {
  signedOut,

  /// The server refused the token: the user must log in again.
  expired,
  signedIn,
}

class Session {
  const Session(this.status, {this.email = '', this.userId});

  final SessionStatus status;

  /// Last email used, to fill the login form. Empty after a voluntary logout.
  final String email;

  /// Null when nobody is logged in.
  final String? userId;

  bool get isSignedIn => status == SessionStatus.signedIn;
}
