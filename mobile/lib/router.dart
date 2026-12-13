import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/view/login_page.dart';
import 'features/auth/view/register_page.dart';
import 'features/auth/view/splash_page.dart';
import 'features/home/view/home_page.dart';

GoRouter createRouter(AuthBloc authBloc) => GoRouter(
  initialLocation: '/splash',
  refreshListenable: _StreamListenable(authBloc.stream),
  redirect: (context, state) {
    final location = state.matchedLocation;
    final isAuthForm = location == '/login' || location == '/register';
    return switch (authBloc.state.status) {
      AuthStatus.unknown ||
      AuthStatus.unreachable => location == '/splash' ? null : '/splash',
      AuthStatus.unauthenticated => isAuthForm ? null : '/login',
      AuthStatus.authenticated =>
        isAuthForm || location == '/splash' ? '/' : null,
    };
  },
  routes: [
    GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
    GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
    GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
    GoRoute(path: '/', builder: (_, _) => const HomePage()),
  ],
);

/// Re-runs the redirect each time the auth state changes.
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
