import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendsnap/core/theme/app_theme.dart';
import 'package:spendsnap/features/home/view/budget_card.dart';

void main() {
  Future<BuildContext> pump(
    WidgetTester tester, {
    required double total,
    double? budget = 1000,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: BudgetCard(
            month: DateTime(2026, 12),
            total: total,
            budget: budget,
          ),
        ),
      ),
    );
    return tester.element(find.byType(BudgetCard));
  }

  Color? barColor(WidgetTester tester) => tester
      .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
      .color;

  testWidgets('shows the total and what is left', (tester) async {
    final context = await pump(tester, total: 250);

    expect(find.text('Dépensé en décembre 2026'), findsOneWidget);
    expect(find.text('250,00 MAD'), findsOneWidget);
    expect(find.text('Reste : 750,00 MAD'), findsOneWidget);
    expect(barColor(tester), Theme.of(context).colorScheme.primary);
    expect(find.byIcon(Icons.warning_amber), findsNothing);
  });

  testWidgets('turns orange above 80 %', (tester) async {
    final context = await pump(tester, total: 850);

    expect(barColor(tester), AppColors.warning(context));
    expect(find.byIcon(Icons.warning_amber), findsOneWidget);
  });

  testWidgets('turns red above 100 %', (tester) async {
    final context = await pump(tester, total: 1200);

    expect(barColor(tester), AppColors.critical(context));
    expect(find.textContaining('Dépassement : 200,00'), findsOneWidget);
  });

  testWidgets('proposes to set a missing budget', (tester) async {
    await pump(tester, total: 10, budget: null);

    expect(find.text('Définir un budget mensuel'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });
}
