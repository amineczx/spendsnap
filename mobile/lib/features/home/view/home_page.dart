import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../auth/bloc/auth_bloc.dart';

/// Placeholder until the expense screens exist.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().state.user;
    // The router leaves this page right after the logout.
    if (user == null) return const Scaffold();
    final theme = Theme.of(context);
    final budget = user.monthlyBudget;
    final money = NumberFormat.currency(locale: 'fr_FR', symbol: user.currency);
    return Scaffold(
      appBar: AppBar(title: const Text('SpendSnap')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Text(
                          'Bonjour, ${user.name}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(user.email),
                        const SizedBox(height: 16),
                        Text(
                          budget == null
                              ? 'Budget mensuel non défini'
                              : 'Budget mensuel : ${money.format(budget)}',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.tonalIcon(
                  onPressed: () =>
                      context.read<AuthBloc>().add(const AuthLogoutRequested()),
                  icon: const Icon(Icons.logout),
                  label: const Text('Se déconnecter'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
