import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../data/expense.dart';
import '../data/expense_filters.dart';
import '../data/expenses_repository.dart';

part 'expenses_event.dart';
part 'expenses_state.dart';

class ExpensesBloc extends Bloc<ExpensesEvent, ExpensesState> {
  ExpensesBloc({required this._repository}) : super(const ExpensesState()) {
    on<ExpensesRequested>(_onRequested);
    on<ExpensesNextPageRequested>(_onNextPage);
    on<ExpensesFiltersChanged>(_onFilters);
    on<ExpenseSwiped>(
      (event, emit) =>
          emit(state.copyWith(hidden: {...state.hidden, event.id})),
    );
    on<ExpenseDeleteUndone>(
      (event, emit) => emit(state.copyWith(hidden: _without(event.id))),
    );
    on<ExpenseDeleteConfirmed>(_onDeleteConfirmed);
    _changes = _repository.changes.listen((_) {
      // Nothing to reload before the list was asked for once.
      if (state.status != ExpensesStatus.initial) {
        add(const ExpensesRequested());
      }
    });
  }

  final ExpensesRepository _repository;
  late final StreamSubscription<void> _changes;

  /// Answers to an older request than this one are ignored.
  int _request = 0;

  Set<int> _without(int id) => {...state.hidden}..remove(id);

  Future<void> _onRequested(
    ExpensesRequested event,
    Emitter<ExpensesState> emit,
  ) async {
    try {
      await _reload(emit, state.filters, pages: state.page);
    } finally {
      event.done?.complete();
    }
  }

  Future<void> _onFilters(
    ExpensesFiltersChanged event,
    Emitter<ExpensesState> emit,
  ) async {
    if (event.filters == state.filters &&
        state.status != ExpensesStatus.initial) {
      return;
    }
    await _reload(emit, event.filters, pages: 1);
  }

  /// Loads the first [pages] pages again, so the scroll position still exists.
  Future<void> _reload(
    Emitter<ExpensesState> emit,
    ExpenseFilters filters, {
    required int pages,
  }) async {
    final request = ++_request;
    final sameFilters = filters == state.filters;
    emit(
      state.copyWith(
        status: ExpensesStatus.loading,
        filters: filters,
        items: sameFilters ? null : const [],
        page: sameFilters ? null : 1,
        total: sameFilters ? null : 0,
        totalAmount: sameFilters ? null : 0,
        loadingMore: false,
        loadMoreFailed: false,
      ),
    );
    try {
      final items = <Expense>[];
      late ExpensePage last;
      var page = 0;
      do {
        page++;
        last = await _repository.list(page: page, filters: filters);
        if (request != _request) return;
        items.addAll(last.items);
      } while (page < pages && items.length < last.total);
      emit(
        state.copyWith(
          status: ExpensesStatus.success,
          items: items,
          page: page,
          total: last.total,
          totalAmount: last.totalAmount,
        ),
      );
    } on ApiException catch (error) {
      if (request != _request) return;
      emit(
        state.copyWith(status: ExpensesStatus.failure, error: error.message),
      );
    }
  }

  Future<void> _onNextPage(
    ExpensesNextPageRequested event,
    Emitter<ExpensesState> emit,
  ) async {
    if (state.status != ExpensesStatus.success ||
        state.loadingMore ||
        (state.loadMoreFailed && !event.retry) ||
        !state.hasMore) {
      return;
    }
    final request = _request;
    emit(state.copyWith(loadingMore: true, loadMoreFailed: false));
    try {
      final next = await _repository.list(
        page: state.page + 1,
        filters: state.filters,
      );
      if (request != _request) return;
      final known = {for (final item in state.items) item.id};
      emit(
        state.copyWith(
          items: [
            ...state.items,
            ...next.items.where((item) => !known.contains(item.id)),
          ],
          page: next.page,
          // An empty page means the list shrank meanwhile: stop asking.
          total: next.items.isEmpty ? state.items.length : next.total,
          totalAmount: next.totalAmount,
          loadingMore: false,
        ),
      );
    } on ApiException catch (error) {
      if (request != _request) return;
      emit(
        state.copyWith(
          loadingMore: false,
          loadMoreFailed: true,
          error: error.message,
        ),
      );
    }
  }

  Future<void> _onDeleteConfirmed(
    ExpenseDeleteConfirmed event,
    Emitter<ExpensesState> emit,
  ) async {
    if (!state.hidden.contains(event.id)) return;
    try {
      // The reload that follows drops the row, which stays hidden meanwhile.
      await _repository.delete(event.id);
    } on ApiException catch (error) {
      emit(state.copyWith(hidden: _without(event.id), error: error.message));
    }
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
