import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/states.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../expenses/view/expense_tile.dart';
import '../bloc/home_bloc.dart';
import '../data/home_repository.dart';
import 'budget_card.dart';
import 'week_chart.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  Future<void> _refresh(BuildContext context) {
    final done = Completer<void>();
    context.read<HomeBloc>().add(HomeRequested(done));
    return done.future;
  }

  @override
  Widget build(BuildContext context) {
    final name = context.select((AuthBloc bloc) => bloc.state.user?.name);
    return Scaffold(
      appBar: AppBar(
        title: Text(name == null ? 'SpendSnap' : 'Bonjour, $name'),
        actions: [
          // Pull to refresh is not obvious with a mouse.
          IconButton(
            tooltip: 'Actualiser',
            onPressed: () =>
                context.read<HomeBloc>().add(const HomeRequested()),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: BlocConsumer<HomeBloc, HomeState>(
        listenWhen: (_, state) => state.error != null && state.data != null,
        listener: (context, state) => showMessage(context, state.error!),
        builder: (context, state) {
          final data = state.data;
          if (data == null) {
            return state.error == null
                ? const Skeleton(heights: [150, 170, 64, 64, 64])
                : MessageView.error(
                    state.error!,
                    onAction: () => _refresh(context),
                  );
          }
          return RefreshIndicator(
            onRefresh: () => _refresh(context),
            child: LayoutBuilder(
              builder: (context, constraints) => ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: pagePadding(constraints.maxWidth),
                children: _content(context, data),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _content(BuildContext context, HomeData data) {
    final stats = data.stats;
    return [
      BudgetCard(
        month: stats.month,
        total: stats.total,
        budget: stats.budget,
        currency: stats.currency,
        onSetBudget: () => context.go('/profile'),
      ),
      const SizedBox(height: 8),
      WeekChart(data.week, currency: stats.currency),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: Text(
              'Dernières dépenses',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          TextButton(
            onPressed: () => context.go('/expenses'),
            child: const Text('Voir tout'),
          ),
        ],
      ),
      if (data.recent.isEmpty)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Aucune dépense pour le moment. Scannez votre premier reçu.',
            textAlign: TextAlign.center,
          ),
        )
      else
        for (final expense in data.recent)
          ExpenseTile(
            expense: expense,
            showDate: true,
            onTap: () => context.push('/expenses/${expense.id}'),
          ),
    ];
  }
}
