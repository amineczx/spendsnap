part of 'stats_bloc.dart';

final class StatsState extends Equatable {
  const StatsState({
    required this.month,
    this.stats,
    this.loading = false,
    this.error,
  });

  final DateTime month;
  final MonthlyStats? stats;
  final bool loading;
  final String? error;

  @override
  List<Object?> get props => [month, stats, loading, error];
}
