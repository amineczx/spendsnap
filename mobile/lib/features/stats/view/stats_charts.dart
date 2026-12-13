import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/categories.dart';
import '../../../core/format/formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../data/monthly_stats.dart';

final _percent = NumberFormat.percentPattern('fr_FR')
  ..maximumFractionDigits = 1;

class CategoryPie extends StatelessWidget {
  const CategoryPie(this.stats, {super.key});

  final MonthlyStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = stats.total;
    double share(double value) => total > 0 ? value / total : 0;
    return Column(
      children: [
        SizedBox(
          height: 220,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 0,
              sections: [
                for (final item in stats.byCategory)
                  _section(context, item, share(item.total)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // The legend carries names and figures, so colour is never alone.
        for (final item in stats.byCategory)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Icon(
                  Category.of(item.category).icon,
                  size: 18,
                  color: Category.of(item.category).color(context),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(item.category)),
                Text(formatMoney(item.total, stats.currency)),
                SizedBox(
                  width: 64,
                  child: Text(
                    _percent.format(share(item.total)),
                    textAlign: TextAlign.end,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  PieChartSectionData _section(
    BuildContext context,
    CategoryTotal item,
    double share,
  ) {
    final color = Category.of(item.category).color(context);
    return PieChartSectionData(
      value: item.total,
      color: color,
      radius: 100,
      // Small slices would have overlapping labels: the legend covers them.
      showTitle: share >= 0.08,
      title: _percent.format(share),
      titlePositionPercentageOffset: 0.65,
      titleStyle: TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 12,
        color: color.computeLuminance() > 0.28 ? Colors.black : Colors.white,
      ),
    );
  }
}

class TrendChart extends StatelessWidget {
  const TrendChart(this.stats, {super.key});

  final MonthlyStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trend = stats.trend;
    final budget = stats.budget;
    final highest = trend.fold<double>(
      budget ?? 0,
      (m, t) => t.total > m ? t.total : m,
    );
    final budgetColor = AppColors.critical(context);
    final compact = NumberFormat.compact(locale: 'fr_FR');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 220,
          child: BarChart(
            BarChartData(
              maxY: highest > 0 ? highest * 1.15 : 1,
              alignment: BarChartAlignment.spaceAround,
              borderData: FlBorderData(show: false),
              gridData: FlGridData(
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: theme.colorScheme.outlineVariant,
                  strokeWidth: 0.5,
                ),
              ),
              extraLinesData: ExtraLinesData(
                horizontalLines: [
                  if (budget != null)
                    HorizontalLine(
                      y: budget,
                      color: budgetColor,
                      strokeWidth: 2,
                      dashArray: [6, 4],
                    ),
                ],
              ),
              titlesData: FlTitlesData(
                rightTitles: const AxisTitles(),
                topTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 48,
                    getTitlesWidget: (value, meta) => value == meta.max
                        ? const SizedBox.shrink()
                        : SideTitleWidget(
                            meta: meta,
                            child: Text(
                              compact.format(value),
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (value, meta) => SideTitleWidget(
                      meta: meta,
                      child: Text(
                        formatMonthShort(trend[value.toInt()].month),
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
                    '${formatMonth(trend[group.x].month)}\n'
                    '${formatMoney(rod.toY, stats.currency)}',
                    TextStyle(color: theme.colorScheme.onInverseSurface),
                  ),
                ),
              ),
              barGroups: [
                for (final (i, month) in trend.indexed)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: month.total,
                        width: 24,
                        // The month on screen stands out.
                        color: month.month == stats.month
                            ? theme.colorScheme.primary
                            : theme.colorScheme.primary.withValues(alpha: 0.5),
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
        if (budget != null) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('- - -  ', style: TextStyle(color: budgetColor)),
              Text('Budget : ${formatMoney(budget, stats.currency)}'),
            ],
          ),
        ],
      ],
    );
  }
}

class TopMerchants extends StatelessWidget {
  const TopMerchants(this.stats, {super.key});

  final MonthlyStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final merchants = stats.topMerchants;
    return Column(
      children: [
        for (final (i, item) in merchants.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${i + 1}. ${item.merchant} (${item.count})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      formatMoney(item.total, stats.currency),
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: item.total / merchants.first.total,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(4),
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
