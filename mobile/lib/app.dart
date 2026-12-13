import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'core/api/api_client.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/expenses/data/expenses_repository.dart';
import 'features/scan/data/scan_repository.dart';
import 'features/settings/bloc/settings_bloc.dart';
import 'features/settings/data/settings_repository.dart';
import 'features/stats/data/stats_repository.dart';
import 'router.dart';

class SpendSnapApp extends StatefulWidget {
  const SpendSnapApp({
    super.key,
    required this.apiClient,
    required this.authRepository,
  });

  final ApiClient apiClient;
  final AuthRepository authRepository;

  @override
  State<SpendSnapApp> createState() => _SpendSnapAppState();
}

class _SpendSnapAppState extends State<SpendSnapApp> {
  late final AuthBloc _authBloc = AuthBloc(repository: widget.authRepository)
    ..add(const AuthStarted());
  late final SettingsBloc _settingsBloc = SettingsBloc(
    repository: SettingsRepository(apiClient: widget.apiClient),
  )..add(const SettingsStarted());
  late final ExpensesRepository _expenses = ExpensesRepository(
    apiClient: widget.apiClient,
  );
  late final GoRouter _router = createRouter(_authBloc);
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  void dispose() {
    _router.dispose();
    _authBloc.close();
    _settingsBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: _expenses),
        RepositoryProvider(
          create: (_) => ScanRepository(apiClient: widget.apiClient),
        ),
        RepositoryProvider(
          create: (_) => StatsRepository(apiClient: widget.apiClient),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _authBloc),
          BlocProvider.value(value: _settingsBloc),
        ],
        child: BlocListener<AuthBloc, AuthState>(
          listenWhen: (previous, state) =>
              previous.status == AuthStatus.authenticated &&
              state.status == AuthStatus.unauthenticated,
          listener: (_, _) {
            // Nothing of the previous session stays behind.
            _expenses.clearCache();
            _messenger.currentState?.clearSnackBars();
          },
          child: BlocSelector<SettingsBloc, SettingsState, ThemeMode>(
            selector: (state) => state.themeMode,
            builder: (context, themeMode) => MaterialApp.router(
              title: 'SpendSnap',
              debugShowCheckedModeBanner: false,
              scaffoldMessengerKey: _messenger,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeMode,
              locale: const Locale('fr', 'FR'),
              supportedLocales: const [Locale('fr', 'FR')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              // Lets the mouse drag lists, as a finger does.
              scrollBehavior: const MaterialScrollBehavior().copyWith(
                dragDevices: PointerDeviceKind.values.toSet(),
              ),
              routerConfig: _router,
            ),
          ),
        ),
      ),
    );
  }
}
