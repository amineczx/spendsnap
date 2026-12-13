import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:spendsnap/core/api/api_exception.dart';
import 'package:spendsnap/features/auth/bloc/auth_bloc.dart';
import 'package:spendsnap/features/auth/data/auth_repository.dart';
import 'package:spendsnap/features/auth/data/user.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  const user = User(id: 1, name: 'Amina', email: 'amina@example.com');
  const login = AuthLoginRequested(email: 'amina@example.com', password: 'x');
  late MockAuthRepository repository;
  late StreamController<void> expirations;

  setUp(() {
    repository = MockAuthRepository();
    expirations = StreamController<void>.broadcast();
    when(() => repository.sessionExpired).thenAnswer((_) => expirations.stream);
  });

  tearDown(() => expirations.close());

  AuthBloc build() => AuthBloc(repository: repository);

  Future<User> loginCall() => repository.login(
    email: any(named: 'email'),
    password: any(named: 'password'),
  );

  blocTest<AuthBloc, AuthState>(
    'restores the session from a stored token',
    setUp: () =>
        when(() => repository.currentUser()).thenAnswer((_) async => user),
    build: build,
    act: (bloc) => bloc.add(const AuthStarted()),
    expect: () => const [AuthState.unknown(), AuthState.authenticated(user)],
  );

  blocTest<AuthBloc, AuthState>(
    'stays on the splash screen when the server is unreachable',
    setUp: () =>
        when(() => repository.currentUser())
            .thenThrow(const ApiException('hors ligne')),
    build: build,
    act: (bloc) => bloc.add(const AuthStarted()),
    expect: () => const [
      AuthState.unknown(),
      AuthState.unreachable('hors ligne'),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'authenticates after a successful login',
    setUp: () => when(loginCall).thenAnswer((_) async => user),
    build: build,
    act: (bloc) => bloc.add(login),
    expect: () => const [
      AuthState.unauthenticated(submitting: true),
      AuthState.authenticated(user),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'exposes the server message when the login fails',
    setUp: () =>
        when(loginCall)
            .thenThrow(const ApiException('refusé', statusCode: 401)),
    build: build,
    act: (bloc) => bloc.add(login),
    expect: () => const [
      AuthState.unauthenticated(submitting: true),
      AuthState.unauthenticated(error: 'refusé'),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'clears the token on logout',
    setUp: () => when(() => repository.logout()).thenAnswer((_) async {}),
    build: build,
    seed: () => const AuthState.authenticated(user),
    act: (bloc) => bloc.add(const AuthLogoutRequested()),
    expect: () => const [AuthState.unauthenticated()],
    verify: (_) => verify(() => repository.logout()).called(1),
  );

  blocTest<AuthBloc, AuthState>(
    'signs out when the session expires',
    build: build,
    seed: () => const AuthState.authenticated(user),
    act: (_) => expirations.add(null),
    expect: () => const [
      AuthState.unauthenticated(error: 'Session expirée, reconnectez-vous.'),
    ],
  );
}
