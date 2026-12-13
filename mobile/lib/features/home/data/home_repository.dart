import 'dart:async';

import 'package:equatable/equatable.dart';

import '../../../core/format/formatters.dart';
import '../../expenses/data/expense.dart';
import '../../expenses/data/expense_filters.dart';
import '../../expenses/data/expenses_repository.dart';
import '../../stats/data/monthly_stats.dart';
import '../../stats/data/stats_repository.dart';

class DayTotal extends Equatable {
  const DayTotal(this.day, this.total);

  final DateTime day;
  final double total;

  @override
  List<Object?> get props => [day, total];
}

class HomeData extends Equatable {
  const HomeData({
    required this.stats,
    required this.week,
    required this.recent,
  });

  final MonthlyStats stats;
  final List<DayTotal> week;
  final List<Expense> recent;

  @override
  List<Object?> get props => [stats, week, recent];
}

class HomeRepository {
  HomeRepository({required this._expenses, required this._stats});

  final ExpensesRepository _expenses;
  final StatsRepository _stats;

  Stream<void> get changes => _expenses.changes;

  Future<HomeData> load({DateTime? now}) async {
    final today = dateOnly(now ?? DateTime.now());
    final days = [
      for (var back = 6; back >= 0; back--)
        DateTime(today.year, today.month, today.day - back),
    ];
    final (
      stats,
      recent,
      week,
    ) = await (
      _stats.monthly(today),
      _expenses.list(size: 5),
      _between(days.first, today),
    ).wait.onError<ParallelWaitError<Object?, (Object?, Object?, Object?)>>((
      error,
      _,
    ) {
      // Report the first failure as if the calls had been made one by one.
      final errors = error.errors as (AsyncError?, AsyncError?, AsyncError?);
      final first = errors.$1 ?? errors.$2 ?? errors.$3!;
      Error.throwWithStackTrace(first.error, first.stackTrace);
    });
    return HomeData(
      stats: stats,
      recent: recent.items,
      week: [
        for (final day in days)
          DayTotal(
            day,
            week
                .where((e) => e.date == day && e.currency == stats.currency)
                .fold(0, (sum, e) => sum + e.amount),
          ),
      ],
    );
  }

  Future<List<Expense>> _between(DateTime from, DateTime to) async {
    final filters = ExpenseFilters(dateFrom: from, dateTo: to);
    final items = <Expense>[];
    for (var page = 1; ; page++) {
      final result = await _expenses.list(
        page: page,
        size: 100,
        filters: filters,
      );
      items.addAll(result.items);
      if (items.length >= result.total || result.items.isEmpty) return items;
    }
  }
}
