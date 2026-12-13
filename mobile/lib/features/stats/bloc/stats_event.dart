part of 'stats_bloc.dart';

sealed class StatsEvent extends Equatable {
  const StatsEvent();

  @override
  List<Object?> get props => [];
}

/// Load [month], or reload the month on screen.
final class StatsRequested extends StatsEvent {
  const StatsRequested([this.month]);

  final DateTime? month;

  @override
  List<Object?> get props => [month];
}
