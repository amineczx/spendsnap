import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../expenses/bloc/expenses_bloc.dart';
import '../../expenses/data/expenses_repository.dart';
import '../../home/bloc/home_bloc.dart';
import '../../home/data/home_repository.dart';
import '../../scan/bloc/scan_bloc.dart';
import '../../scan/data/scan_repository.dart';
import '../../stats/bloc/stats_bloc.dart';
import '../../stats/data/stats_repository.dart';

/// Bottom navigation and the blocs of a signed-in session.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final expenses = context.read<ExpensesRepository>();
    final stats = context.read<StatsRepository>();
    final scanIcon = CircleAvatar(
      radius: 24,
      backgroundColor: colors.primary,
      child: Icon(Icons.document_scanner, color: colors.onPrimary),
    );
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => HomeBloc(
            repository: HomeRepository(expenses: expenses, stats: stats),
          )..add(const HomeRequested()),
        ),
        BlocProvider(
          create: (_) =>
              ExpensesBloc(repository: expenses)
                ..add(const ExpensesRequested()),
        ),
        BlocProvider(
          create: (context) => ScanBloc(
            repository: context.read<ScanRepository>(),
            expenses: expenses,
          ),
        ),
        BlocProvider(
          create: (_) =>
              StatsBloc(repository: stats, changes: expenses.changes)
                ..add(const StatsRequested()),
        ),
      ],
      child: Scaffold(
        body: shell,
        bottomNavigationBar: NavigationBar(
          height: 76,
          selectedIndex: shell.currentIndex,
          // Tapping the current tab goes back to its first screen.
          onDestinationSelected: (index) => shell.goBranch(
            index,
            initialLocation: index == shell.currentIndex,
          ),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Accueil',
            ),
            const NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Dépenses',
            ),
            NavigationDestination(
              icon: scanIcon,
              selectedIcon: scanIcon,
              label: 'Scanner',
            ),
            const NavigationDestination(
              icon: Icon(Icons.pie_chart_outline),
              selectedIcon: Icon(Icons.pie_chart),
              label: 'Statistiques',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}
