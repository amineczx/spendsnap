import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/view/login_page.dart';
import 'features/auth/view/register_page.dart';
import 'features/auth/view/splash_page.dart';
import 'features/expenses/data/expense.dart';
import 'features/expenses/view/expense_detail_page.dart';
import 'features/expenses/view/expense_form_page.dart';
import 'features/expenses/view/expenses_page.dart';
import 'features/home/view/home_page.dart';
import 'features/scan/view/scan_page.dart';
import 'features/settings/view/profile_page.dart';
import 'features/shell/view/app_shell.dart';
import 'features/stats/view/stats_page.dart';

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
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => AppShell(shell: shell),
      branches: [
        for (final (path, page) in const [
          ('/', HomePage()),
          ('/expenses', ExpensesPage()),
          ('/scan', ScanPage()),
          ('/stats', StatsPage()),
          ('/profile', ProfilePage()),
        ])
          StatefulShellBranch(
            routes: [GoRoute(path: path, builder: (_, _) => page)],
          ),
      ],
    ),
    // Full screen pages, above the navigation bar.
    GoRoute(path: '/expenses/new', builder: (_, _) => const ExpenseFormPage()),
    GoRoute(
      path: '/expenses/:id',
      redirect: (_, state) =>
          int.tryParse(state.pathParameters['id']!) == null ? '/' : null,
      builder: (_, state) =>
          ExpenseDetailPage(id: int.parse(state.pathParameters['id']!)),
      routes: [
        GoRoute(
          path: 'edit',
          builder: (_, state) => ExpenseFormPage(
            id: int.parse(state.pathParameters['id']!),
            expense: state.extra is Expense ? state.extra! as Expense : null,
          ),
        ),
      ],
    ),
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
