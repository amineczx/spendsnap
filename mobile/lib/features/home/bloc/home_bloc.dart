import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../data/home_repository.dart';

sealed class HomeEvent {
  const HomeEvent();
}

final class HomeRequested extends HomeEvent {
  const HomeRequested([this.done]);

  /// Completed once loaded, for pull to refresh.
  final Completer<void>? done;
}

final class HomeState extends Equatable {
  const HomeState({this.data, this.loading = false, this.error});

  final HomeData? data;
  final bool loading;
  final String? error;

  @override
  List<Object?> get props => [data, loading, error];
}

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc({required this._repository}) : super(const HomeState()) {
    on<HomeRequested>(_onRequested);
    _changes = _repository.changes.listen((_) => add(const HomeRequested()));
  }

  final HomeRepository _repository;
  late final StreamSubscription<void> _changes;
  int _request = 0;

  Future<void> _onRequested(
    HomeRequested event,
    Emitter<HomeState> emit,
  ) async {
    final request = ++_request;
    emit(HomeState(data: state.data, loading: true));
    try {
      final data = await _repository.load();
      if (request == _request) emit(HomeState(data: data));
    } on ApiException catch (error) {
      if (request == _request) {
        emit(HomeState(data: state.data, error: error.message));
      }
    } finally {
      event.done?.complete();
    }
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
