part of 'auth_bloc.dart';

enum AuthStatus {
  /// Stored token not checked yet.
  unknown,

  /// A token exists but the server cannot be reached.
  unreachable,
  authenticated,
  unauthenticated,
}

final class AuthState extends Equatable {
  const AuthState._(
    this.status, {
    this.user,
    this.error,
    this.submitting = false,
  });

  const AuthState.unknown() : this._(AuthStatus.unknown);

  const AuthState.unreachable(String error)
    : this._(AuthStatus.unreachable, error: error);

  const AuthState.authenticated(User user)
    : this._(AuthStatus.authenticated, user: user);

  const AuthState.unauthenticated({String? error, bool submitting = false})
    : this._(AuthStatus.unauthenticated, error: error, submitting: submitting);

  final AuthStatus status;
  final User? user;
  final String? error;
  final bool submitting;

  @override
  List<Object?> get props => [status, user, error, submitting];
}
