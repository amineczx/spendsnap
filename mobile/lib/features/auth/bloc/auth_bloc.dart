import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../data/auth_repository.dart';
import '../data/user.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this._repository}) : super(const AuthState.unknown()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(
      (event, emit) => _signIn(
        emit,
        () => _repository.login(email: event.email, password: event.password),
      ),
    );
    on<AuthRegisterRequested>(
      (event, emit) => _signIn(
        emit,
        () => _repository.register(
          name: event.name,
          email: event.email,
          password: event.password,
        ),
      ),
    );
    on<AuthLogoutRequested>(_onLogout);
    on<AuthErrorCleared>((event, emit) {
      if (state.status == AuthStatus.unauthenticated && !state.submitting) {
        emit(const AuthState.unauthenticated());
      }
    });
    on<AuthUserUpdated>((event, emit) {
      if (state.status == AuthStatus.authenticated) {
        emit(AuthState.authenticated(event.user));
      }
    });
    on<_AuthSessionExpired>(
      (event, emit) => emit(
        const AuthState.unauthenticated(
          error: 'Session expirée, reconnectez-vous.',
        ),
      ),
    );
    _expirations = _repository.sessionExpired.listen(
      (_) => add(const _AuthSessionExpired()),
    );
  }

  final AuthRepository _repository;
  late final StreamSubscription<void> _expirations;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    emit(const AuthState.unknown());
    try {
      final user = await _repository.currentUser();
      emit(
        user == null
            ? const AuthState.unauthenticated()
            : AuthState.authenticated(user),
      );
    } on ApiException catch (error) {
      emit(AuthState.unreachable(error.message));
    }
  }

  Future<void> _signIn(
    Emitter<AuthState> emit,
    Future<User> Function() action,
  ) async {
    if (state.submitting) return;
    emit(const AuthState.unauthenticated(submitting: true));
    try {
      emit(AuthState.authenticated(await action()));
    } on ApiException catch (error) {
      emit(AuthState.unauthenticated(error: error.message));
    }
  }

  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _repository.logout();
    emit(const AuthState.unauthenticated());
  }

  @override
  Future<void> close() async {
    await _expirations.cancel();
    return super.close();
  }
}
