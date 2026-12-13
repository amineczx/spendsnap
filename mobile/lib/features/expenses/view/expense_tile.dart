import 'package:flutter/material.dart';

import '../../../core/categories.dart';
import '../../../core/format/formatters.dart';
import '../data/expense.dart';

class ExpenseTile extends StatelessWidget {
  const ExpenseTile({
    super.key,
    required this.expense,
    required this.onTap,
    this.showDate = false,
  });

  final Expense expense;
  final VoidCallback onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: CategoryAvatar(expense.category),
      title: Text(
        expense.merchant,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        [if (showDate) formatDate(expense.date), expense.category].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (expense.hasReceipt)
            const Padding(
              padding: EdgeInsets.only(right: 6),
              child: Icon(Icons.receipt_long, size: 16, semanticLabel: 'Reçu'),
            ),
          Text(
            formatMoney(expense.amount, expense.currency),
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ],
      ),
    );
  }
}
