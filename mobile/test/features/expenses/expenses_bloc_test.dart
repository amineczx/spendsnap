import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:spendsnap/core/api/api_exception.dart';
import 'package:spendsnap/features/expenses/bloc/expenses_bloc.dart';
import 'package:spendsnap/features/expenses/data/expense.dart';
import 'package:spendsnap/features/expenses/data/expense_filters.dart';
import 'package:spendsnap/features/expenses/data/expenses_repository.dart';

class MockExpensesRepository extends Mock implements ExpensesRepository {}

Expense expense(int id) => Expense(
  id: id,
  merchant: 'Marjane $id',
  amount: 10,
  date: DateTime(2026, 12, 13),
  category: 'Courses',
);

ExpensePage pageOf(List<int> ids, {required int total, int page = 1}) =>
    ExpensePage(
      items: ids.map(expense).toList(),
      total: total,
      totalAmount: total * 10,
      page: page,
    );

void main() {
  late MockExpensesRepository repository;

  setUpAll(() => registerFallbackValue(const ExpenseFilters()));

  setUp(() {
    repository = MockExpensesRepository();
    when(() => repository.changes).thenAnswer((_) => const Stream.empty());
  });

  void answer(int page, ExpensePage result) => when(
    () => repository.list(
      page: page,
      filters: any(named: 'filters'),
    ),
  ).thenAnswer((_) async => result);

  ExpensesBloc build() => ExpensesBloc(repository: repository);

  ExpensesState loaded() => ExpensesState(
    status: ExpensesStatus.success,
    items: [expense(1), expense(2)],
    total: 3,
    totalAmount: 30,
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'loads the first page',
    setUp: () => answer(1, pageOf([1, 2], total: 3)),
    build: build,
    act: (bloc) => bloc.add(const ExpensesRequested()),
    expect: () => [
      const ExpensesState(status: ExpensesStatus.loading),
      loaded(),
    ],
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'appends the next page without duplicates',
    setUp: () => answer(2, pageOf([2, 3], total: 3, page: 2)),
    build: build,
    seed: loaded,
    act: (bloc) => bloc.add(const ExpensesNextPageRequested()),
    skip: 1,
    verify: (bloc) {
      expect(bloc.state.items.map((e) => e.id), [1, 2, 3]);
      expect(bloc.state.hasMore, isFalse);
    },
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'does not retry a failed page until asked',
    setUp: () =>
        when(() => repository.list(page: 2, filters: any(named: 'filters')))
            .thenThrow(const ApiException('hors ligne')),
    build: build,
    seed: loaded,
    act: (bloc) async {
      bloc.add(const ExpensesNextPageRequested());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const ExpensesNextPageRequested());
    },
    verify: (bloc) {
      expect(bloc.state.loadMoreFailed, isTrue);
      verify(() => repository.list(page: 2, filters: any(named: 'filters')))
          .called(1);
    },
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'restarts from the first page when the filters change',
    setUp: () => answer(1, pageOf([3], total: 1)),
    build: build,
    seed: loaded,
    act: (bloc) => bloc.add(
      const ExpensesFiltersChanged(ExpenseFilters(category: 'Santé')),
    ),
    verify: (bloc) {
      expect(bloc.state.filters.category, 'Santé');
      expect(bloc.state.items.map((e) => e.id), [3]);
    },
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'hides a swiped expense and brings it back on undo',
    build: build,
    seed: loaded,
    act: (bloc) => bloc
      ..add(const ExpenseSwiped(1))
      ..add(const ExpenseDeleteUndone(1))
      ..add(const ExpenseDeleteConfirmed(1)),
    expect: () => [
      isA<ExpensesState>().having((s) => s.visible.length, 'visible', 1),
      isA<ExpensesState>().having((s) => s.visible.length, 'visible', 2),
    ],
    verify: (_) => verifyNever(() => repository.delete(any())),
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'deletes once the undo delay is over',
    setUp: () => when(() => repository.delete(1)).thenAnswer((_) async {}),
    build: build,
    seed: loaded,
    act: (bloc) => bloc
      ..add(const ExpenseSwiped(1))
      ..add(const ExpenseDeleteConfirmed(1)),
    verify: (_) => verify(() => repository.delete(1)).called(1),
  );

  blocTest<ExpensesBloc, ExpensesState>(
    'shows the row again when the deletion fails',
    setUp: () =>
        when(() => repository.delete(1))
            .thenThrow(const ApiException('refusé')),
    build: build,
    seed: loaded,
    act: (bloc) => bloc
      ..add(const ExpenseSwiped(1))
      ..add(const ExpenseDeleteConfirmed(1)),
    verify: (bloc) {
      expect(bloc.state.visible.length, 2);
      expect(bloc.state.error, 'refusé');
    },
  );
}
