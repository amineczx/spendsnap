import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format/formatters.dart';
import '../../../core/widgets/states.dart';
import '../bloc/stats_bloc.dart';
import '../data/monthly_stats.dart';
import 'stats_charts.dart';

class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistiques')),
      body: BlocBuilder<StatsBloc, StatsState>(
        builder: (context, state) => Column(
          children: [
            _MonthSelector(state.month),
            SizedBox(
              height: 4,
              child: state.loading && state.stats != null
                  ? const LinearProgressIndicator()
                  : null,
            ),
            Expanded(child: _content(context, state)),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, StatsState state) {
    final stats = state.stats;
    if (stats == null) {
      return state.error == null
          ? const Skeleton(heights: [220, 220, 160])
          : MessageView.error(
              state.error!,
              onAction: () =>
                  context.read<StatsBloc>().add(const StatsRequested()),
            );
    }
    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: pagePadding(constraints.maxWidth),
        children: _cards(context, stats, state.error),
      ),
    );
  }

  List<Widget> _cards(BuildContext context, MonthlyStats stats, String? error) {
    final theme = Theme.of(context);
    Widget card(String title, Widget child) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      ),
    );

    return [
      if (error != null) Text(error, textAlign: TextAlign.center),
      Text(
        '${formatMoney(stats.total, stats.currency)} · '
        '${stats.count} dépense${stats.count > 1 ? 's' : ''}',
        textAlign: TextAlign.center,
        style: theme.textTheme.titleLarge,
      ),
      const SizedBox(height: 12),
      card(
        'Par catégorie',
        stats.byCategory.isEmpty
            ? const Text('Aucune dépense ce mois-ci.')
            : CategoryPie(stats),
      ),
      card('Sur 6 mois', TrendChart(stats)),
      if (stats.topMerchants.isNotEmpty)
        card('Top 5 des marchands', TopMerchants(stats)),
    ];
  }
}

class _MonthSelector extends StatelessWidget {
  const _MonthSelector(this.month);

  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<StatsBloc>();
    void show(int offset) =>
        bloc.add(StatsRequested(DateTime(month.year, month.month + offset)));
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Mois précédent',
          onPressed: () => show(-1),
          icon: const Icon(Icons.chevron_left),
        ),
        SizedBox(
          width: 180,
          child: Text(
            formatMonth(month),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          tooltip: 'Mois suivant',
          onPressed: month.isBefore(bloc.currentMonth) ? () => show(1) : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
