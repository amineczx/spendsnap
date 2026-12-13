import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../data/monthly_stats.dart';
import '../data/stats_repository.dart';

part 'stats_event.dart';
part 'stats_state.dart';

class StatsBloc extends Bloc<StatsEvent, StatsState> {
  StatsBloc({
    required this._repository,
    required Stream<void> changes,
    DateTime? now,
  }) : currentMonth = _monthOf(now ?? DateTime.now()),
       super(StatsState(month: _monthOf(now ?? DateTime.now()))) {
    on<StatsRequested>(
      (event, emit) => _load(emit, _monthOf(event.month ?? state.month)),
    );
    _changes = changes.listen((_) => add(const StatsRequested()));
  }

  /// The month selector does not go past this one.
  final DateTime currentMonth;
  final StatsRepository _repository;
  late final StreamSubscription<void> _changes;
  int _request = 0;

  static DateTime _monthOf(DateTime date) => DateTime(date.year, date.month);

  Future<void> _load(Emitter<StatsState> emit, DateTime month) async {
    final request = ++_request;
    final previous = month == state.month ? state.stats : null;
    emit(StatsState(month: month, stats: previous, loading: true));
    try {
      final stats = await _repository.monthly(month);
      if (request == _request) {
        emit(StatsState(month: month, stats: stats));
      }
    } on ApiException catch (error) {
      if (request == _request) {
        emit(StatsState(month: month, stats: previous, error: error.message));
      }
    }
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
