import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/formatters.dart';
import '../../../core/widgets/states.dart';
import '../bloc/expenses_bloc.dart';
import '../data/expense.dart';
import 'expense_tile.dart';
import 'filters_sheet.dart';

class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  final _search = TextEditingController();
  Timer? _debounce;

  ExpensesBloc get _bloc => context.read<ExpensesBloc>();

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _bloc.add(ExpensesFiltersChanged(_bloc.state.filters.withQuery(text)));
    });
  }

  Future<void> _openFilters() async {
    final filters = await showFiltersSheet(context, _bloc.state.filters);
    if (filters != null && mounted) {
      _bloc.add(ExpensesFiltersChanged(filters));
    }
  }

  Future<void> _refresh() {
    final done = Completer<void>();
    _bloc.add(ExpensesRequested(done));
    return done.future;
  }

  void _swipe(Expense expense) {
    // The bloc is kept: the answer can arrive after the row is gone.
    final bloc = _bloc..add(ExpenseSwiped(expense.id));
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger
        .showSnackBar(
          SnackBar(
            content: Text('${expense.merchant} supprimée'),
            duration: const Duration(seconds: 4),
            persist: false,
            action: SnackBarAction(
              label: 'Annuler',
              onPressed: () {
                if (!bloc.isClosed) bloc.add(ExpenseDeleteUndone(expense.id));
              },
            ),
          ),
        )
        .closed
        .then((reason) {
          if (reason != SnackBarClosedReason.action && !bloc.isClosed) {
            bloc.add(ExpenseDeleteConfirmed(expense.id));
          }
        });
  }

  /// Asks for the next page when the end of the list is close.
  bool _onMetrics(ScrollMetrics metrics) {
    if (metrics.axis == Axis.vertical && metrics.extentAfter < 400) {
      _bloc.add(const ExpensesNextPageRequested());
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dépenses')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/expenses/new'),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: BlocConsumer<ExpensesBloc, ExpensesState>(
        listenWhen: (_, state) => state.error != null && state.items.isNotEmpty,
        listener: (context, state) => showMessage(context, state.error!),
        builder: (context, state) => Column(
          children: [
            _SearchBar(
              controller: _search,
              filterCount: state.filters.sheetCount,
              onChanged: _onSearch,
              onFilters: _openFilters,
            ),
            Expanded(child: _content(state)),
          ],
        ),
      ),
    );
  }

  Widget _content(ExpensesState state) {
    if (state.items.isEmpty) {
      switch (state.status) {
        case ExpensesStatus.initial || ExpensesStatus.loading:
          return const Skeleton(heights: [64, 64, 64, 64, 64, 64]);
        case ExpensesStatus.failure:
          return MessageView.error(
            state.error ?? 'Réessayez dans un instant.',
            onAction: () => _bloc.add(const ExpensesRequested()),
          );
        case ExpensesStatus.success:
      }
    }
    final visible = state.visible;
    if (visible.isEmpty && !state.hasMore) {
      return MessageView(
        icon: Icons.receipt_long,
        title: state.filters.isEmpty
            ? 'Aucune dépense pour le moment'
            : 'Aucune dépense ne correspond',
        message: state.filters.isEmpty
            ? 'Scannez un reçu ou ajoutez une dépense.'
            : 'Modifiez la recherche ou les filtres.',
      );
    }
    // Days are headers, expenses are rows of one flat list.
    final rows = <Object>[];
    DateTime? day;
    for (final expense in visible) {
      if (expense.date != day) rows.add(day = expense.date);
      rows.add(expense);
    }
    final hidden = state.items.where((e) => state.hidden.contains(e.id));
    final count = state.total - hidden.length;
    final amount =
        state.totalAmount - hidden.fold<double>(0, (sum, e) => sum + e.amount);
    return RefreshIndicator(
      onRefresh: _refresh,
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => _onMetrics(n.metrics),
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (n) => _onMetrics(n.metrics),
          child: LayoutBuilder(
            builder: (context, constraints) => ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: pagePadding(constraints.maxWidth, bottom: 88),
              itemCount: rows.length + 2,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Text(
                    '$count dépense${count > 1 ? 's' : ''} · '
                    '${formatMoney(amount)}',
                    style: Theme.of(context).textTheme.labelLarge,
                  );
                }
                if (index == rows.length + 1) return _footer(state);
                final row = rows[index - 1];
                if (row is Expense) return _dismissible(row);
                return Padding(
                  padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
                  child: Text(
                    formatDayHeader(row as DateTime),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _dismissible(Expense expense) {
    final colors = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey(expense.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _swipe(expense),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: colors.errorContainer,
        child: Icon(Icons.delete, color: colors.onErrorContainer),
      ),
      child: ExpenseTile(
        expense: expense,
        onTap: () => context.push('/expenses/${expense.id}'),
      ),
    );
  }

  Widget _footer(ExpensesState state) {
    if (state.loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (state.loadMoreFailed) {
      return TextButton.icon(
        onPressed: () =>
            _bloc.add(const ExpensesNextPageRequested(retry: true)),
        icon: const Icon(Icons.refresh),
        label: const Text('Charger la suite'),
      );
    }
    return const SizedBox.shrink();
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.filterCount,
    required this.onChanged,
    required this.onFilters,
  });

  final TextEditingController controller;
  final int filterCount;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilters;

  @override
  Widget build(BuildContext context) => ContentWidth(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              maxLength: 100,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Rechercher un marchand ou une note',
                prefixIcon: Icon(Icons.search),
                counterText: '',
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Badge.count(
            count: filterCount,
            isLabelVisible: filterCount > 0,
            child: IconButton.filledTonal(
              tooltip: 'Filtres',
              onPressed: onFilters,
              icon: const Icon(Icons.tune),
            ),
          ),
        ],
      ),
    ),
  );
}
