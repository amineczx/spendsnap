import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:spendsnap/core/api/api_exception.dart';
import 'package:spendsnap/features/stats/bloc/stats_bloc.dart';
import 'package:spendsnap/features/stats/data/monthly_stats.dart';
import 'package:spendsnap/features/stats/data/stats_repository.dart';

class MockStatsRepository extends Mock implements StatsRepository {}

void main() {
  final december = DateTime(2026, 12);
  final november = DateTime(2026, 11);
  MonthlyStats statsOf(DateTime month) =>
      MonthlyStats(month: month, total: month.month * 100, count: 1);
  late MockStatsRepository repository;
  late StreamController<void> changes;

  setUp(() {
    repository = MockStatsRepository();
    changes = StreamController<void>.broadcast();
    for (final month in [december, november]) {
      when(() => repository.monthly(month))
          .thenAnswer((_) async => statsOf(month));
    }
  });

  tearDown(() => changes.close());

  StatsBloc build() => StatsBloc(
    repository: repository,
    changes: changes.stream,
    now: DateTime(2026, 12, 13),
  );

  blocTest<StatsBloc, StatsState>(
    'loads the current month',
    build: build,
    act: (bloc) => bloc.add(const StatsRequested()),
    expect: () => [
      StatsState(month: december, loading: true),
      StatsState(month: december, stats: statsOf(december)),
    ],
  );

  blocTest<StatsBloc, StatsState>(
    'switches month without showing the previous figures',
    build: build,
    seed: () => StatsState(month: december, stats: statsOf(december)),
    act: (bloc) => bloc.add(StatsRequested(november)),
    expect: () => [
      StatsState(month: november, loading: true),
      StatsState(month: november, stats: statsOf(november)),
    ],
  );

  blocTest<StatsBloc, StatsState>(
    'ignores the late answer for a month left behind',
    setUp: () => when(() => repository.monthly(december)).thenAnswer(
      (_) => Future.delayed(
        const Duration(milliseconds: 20),
        () => statsOf(december),
      ),
    ),
    build: build,
    act: (bloc) => bloc
      ..add(const StatsRequested())
      ..add(StatsRequested(november)),
    wait: const Duration(milliseconds: 40),
    verify: (bloc) => expect(bloc.state.stats, statsOf(november)),
  );

  blocTest<StatsBloc, StatsState>(
    'reports a failure',
    setUp: () =>
        when(() => repository.monthly(december))
            .thenThrow(const ApiException('hors ligne')),
    build: build,
    act: (bloc) => bloc.add(const StatsRequested()),
    skip: 1,
    expect: () => [StatsState(month: december, error: 'hors ligne')],
  );

  blocTest<StatsBloc, StatsState>(
    'reloads after the expenses changed',
    build: build,
    act: (_) => changes.add(null),
    verify: (_) => verify(() => repository.monthly(december)).called(1),
  );
}
