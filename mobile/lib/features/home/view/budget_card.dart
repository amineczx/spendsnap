import 'package:flutter/material.dart';

import '../../../core/format/formatters.dart';
import '../../../core/theme/app_theme.dart';

/// Spending of the month against the budget.
class BudgetCard extends StatelessWidget {
  const BudgetCard({
    super.key,
    required this.month,
    required this.total,
    required this.budget,
    this.currency = 'MAD',
    this.onSetBudget,
  });

  final DateTime month;
  final double total;
  final double? budget;
  final String currency;
  final VoidCallback? onSetBudget;

  /// Orange above 80 % of the budget, red above 100 %.
  static Color barColor(BuildContext context, double ratio) => ratio > 1
      ? AppColors.critical(context)
      : ratio > 0.8
      ? AppColors.warning(context)
      : Theme.of(context).colorScheme.primary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final budget = this.budget;
    // A budget of zero is exceeded by any spending.
    final ratio = budget == null
        ? 0.0
        : budget > 0
        ? total / budget
        : (total > 0 ? 2.0 : 0.0);
    final remaining = (budget ?? 0) - total;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Dépensé en ${formatMonth(month).toLowerCase()}',
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            Text(
              formatMoney(total, currency),
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            if (budget == null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onSetBudget,
                  icon: const Icon(Icons.savings),
                  label: const Text('Définir un budget mensuel'),
                ),
              )
            else ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: ratio.clamp(0, 1),
                  minHeight: 10,
                  color: barColor(context, ratio),
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  semanticsLabel: 'Part du budget utilisée',
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 16,
                runSpacing: 4,
                children: [
                  Text('Budget : ${formatMoney(budget, currency)}'),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (ratio > 0.8) ...[
                        Icon(
                          Icons.warning_amber,
                          size: 18,
                          color: barColor(context, ratio),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        remaining >= 0
                            ? 'Reste : ${formatMoney(remaining, currency)}'
                            : 'Dépassement : '
                                  '${formatMoney(-remaining, currency)}',
                        style: theme.textTheme.titleSmall,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
