part of 'expenses_bloc.dart';

sealed class ExpensesEvent extends Equatable {
  const ExpensesEvent();

  @override
  List<Object?> get props => [];
}

/// First load, retry or refresh.
final class ExpensesRequested extends ExpensesEvent {
  const ExpensesRequested([this.done]);

  /// Completed once loaded, for pull to refresh.
  final Completer<void>? done;
}

final class ExpensesNextPageRequested extends ExpensesEvent {
  const ExpensesNextPageRequested({this.retry = false});

  /// Asked by the user after a failure; scrolling alone does not retry.
  final bool retry;

  @override
  List<Object?> get props => [retry];
}

final class ExpensesFiltersChanged extends ExpensesEvent {
  const ExpensesFiltersChanged(this.filters);

  final ExpenseFilters filters;

  @override
  List<Object?> get props => [filters];
}

/// Row swiped away: hidden now, deleted only if the user does not undo.
final class ExpenseSwiped extends ExpensesEvent {
  const ExpenseSwiped(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}

final class ExpenseDeleteUndone extends ExpensesEvent {
  const ExpenseDeleteUndone(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}

final class ExpenseDeleteConfirmed extends ExpensesEvent {
  const ExpenseDeleteConfirmed(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}
