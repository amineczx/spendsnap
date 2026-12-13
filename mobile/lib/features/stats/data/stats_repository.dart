import '../../../core/api/api_client.dart';
import '../../../core/api/guard.dart';
import '../../../core/format/formatters.dart';
import 'monthly_stats.dart';

class StatsRepository {
  StatsRepository({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  Future<MonthlyStats> monthly(DateTime month) async => MonthlyStats.fromJson(
    await guard(
      () => _api.dio.get<Map<String, dynamic>>(
        '/stats/monthly',
        queryParameters: {'month': apiMonth(month)},
      ),
    ),
  );
}
