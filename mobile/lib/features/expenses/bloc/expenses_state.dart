part of 'expenses_bloc.dart';

enum ExpensesStatus { initial, loading, success, failure }

final class ExpensesState extends Equatable {
  const ExpensesState({
    this.status = ExpensesStatus.initial,
    this.items = const [],
    this.hidden = const {},
    this.filters = const ExpenseFilters(),
    this.page = 1,
    this.total = 0,
    this.totalAmount = 0,
    this.loadingMore = false,
    this.loadMoreFailed = false,
    this.error,
  });

  final ExpensesStatus status;
  final List<Expense> items;

  /// Ids swiped away whose deletion can still be undone.
  final Set<int> hidden;
  final ExpenseFilters filters;
  final int page;
  final int total;
  final double totalAmount;
  final bool loadingMore;
  final bool loadMoreFailed;

  /// Set only by the emission that reports the failure.
  final String? error;

  List<Expense> get visible => [
    for (final item in items)
      if (!hidden.contains(item.id)) item,
  ];

  bool get hasMore => items.length < total;

  ExpensesState copyWith({
    ExpensesStatus? status,
    List<Expense>? items,
    Set<int>? hidden,
    ExpenseFilters? filters,
    int? page,
    int? total,
    double? totalAmount,
    bool? loadingMore,
    bool? loadMoreFailed,
    String? error,
  }) => ExpensesState(
    status: status ?? this.status,
    items: items ?? this.items,
    hidden: hidden ?? this.hidden,
    filters: filters ?? this.filters,
    page: page ?? this.page,
    total: total ?? this.total,
    totalAmount: totalAmount ?? this.totalAmount,
    loadingMore: loadingMore ?? this.loadingMore,
    loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    error: error,
  );

  @override
  List<Object?> get props => [
    status, items, hidden, filters, page, total, totalAmount, loadingMore,
    loadMoreFailed, error, //
  ];
}
