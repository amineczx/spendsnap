import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/format/formatters.dart';
import '../data/home_repository.dart';

/// Small bars for the last seven days.
class WeekChart extends StatelessWidget {
  const WeekChart(this.days, {super.key, this.currency = 'MAD'});

  final List<DayTotal> days;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = days.fold<double>(0, (sum, d) => sum + d.total);
    final highest = days.fold<double>(0, (m, d) => d.total > m ? d.total : m);
    final weekday = DateFormat('E', 'fr_FR');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('7 derniers jours', style: theme.textTheme.titleMedium),
            Text(formatMoney(total, currency)),
            const SizedBox(height: 12),
            SizedBox(
              height: 110,
              child: BarChart(
                BarChartData(
                  maxY: highest > 0 ? highest * 1.05 : 1,
                  alignment: BarChartAlignment.spaceAround,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    topTitles: const AxisTitles(),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 26,
                        getTitlesWidget: (value, meta) => SideTitleWidget(
                          meta: meta,
                          child: Text(
                            weekday.format(days[value.toInt()].day),
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipColor: (_) => theme.colorScheme.inverseSurface,
                      getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                        '${formatDate(days[group.x].day)}\n'
                        '${formatMoney(rod.toY, currency)}',
                        TextStyle(color: theme.colorScheme.onInverseSurface),
                      ),
                    ),
                  ),
                  barGroups: [
                    for (final (i, day) in days.indexed)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: day.total,
                            width: 18,
                            color: theme.colorScheme.primary,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
