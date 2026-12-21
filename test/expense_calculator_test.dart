import 'package:flutter_test/flutter_test.dart';

import 'package:smartexpense_dashboard/models/expense.dart';
import 'package:smartexpense_dashboard/models/stats_models.dart';
import 'package:smartexpense_dashboard/services/expense_calculator.dart';
import 'package:smartexpense_dashboard/services/stats_calculator.dart';

/// La façade doit donner exactement les résultats de stats_calculator
/// (celui de l'écran Statistiques). Données de démonstration uniquement.
void main() {
  final StatsPeriod nov = StatsPeriod(2026, 11);
  final StatsPeriod dec = StatsPeriod(2026, 12);

  Expense e(double amount, String category, DateTime date) => Expense(
    description: 'démo',
    amountMad: amount,
    date: date,
    category: category,
  );

  final List<Expense> demo = <Expense>[
    e(120.5, 'Transport', DateTime(2026, 12, 2)),
    e(79.5, 'Transport', DateTime(2026, 12, 10)),
    e(300, 'Alimentation', DateTime(2026, 12, 5)),
    e(0.1, 'Études', DateTime(2026, 12, 31, 23, 59)),
    e(50, '', DateTime(2026, 12, 15)), // -> « Non classée »
    e(100, 'Transport', DateTime(2026, 11, 20)),
    e(999, 'Alimentation', DateTime(2027, 1, 1)), // hors période
  ];

  test('totaux identiques à stats_calculator', () {
    final List<Expense> inDec = filterByPeriod(demo, dec);
    expect(monthTotal(demo, dec), totalOf(inDec));
    expect(monthTotal(demo, dec), 550.1);

    final expected = totalsByCategory(inDec);
    final actual = monthCategoryTotals(demo, dec);
    expect(actual.length, expected.length);
    for (int i = 0; i < actual.length; i++) {
      expect(actual[i].category, expected[i].category);
      expect(actual[i].amountMad, expected[i].amountMad);
      expect(actual[i].percent, expected[i].percent);
    }
  });

  test('total d\'une catégorie, nombre de dépenses, dominante', () {
    expect(categoryTotalOf(demo, dec, 'Transport')!.amountMad, 200);
    expect(categoryTotalOf(demo, dec, 'Non classée')!.amountMad, 50);
    expect(categoryTotalOf(demo, dec, 'Santé'), isNull);
    expect(expenseCountOf(demo, dec), 5);
    expect(expenseCountOf(demo, dec, category: 'Transport'), 2);
    expect(dominantCategoryOf(demo, dec)!.category, 'Alimentation');
  });

  test('comparaison avec le mois précédent = comparePeriods', () {
    final PeriodComparison c = compareWithPrevious(demo, dec);
    final PeriodComparison ref = comparePeriods(demo, nov, dec);
    expect(c.totalA, ref.totalA);
    expect(c.totalB, ref.totalB);
    expect(c.deltaMad, ref.deltaMad);
    expect(c.totalA, 100);
  });

  test('budget restant et dépassement', () {
    final BudgetSnapshot ok = budgetSnapshot(demo, dec, 1000);
    expect(ok.remaining, 449.9);
    expect(ok.isOver, isFalse);

    final BudgetSnapshot over = budgetSnapshot(demo, dec, 500);
    expect(over.remaining, closeTo(-50.1, 1e-9));
    expect(over.isOver, isTrue);

    expect(budgetSnapshot(demo, dec, 0).ratio, isNull);
  });

  test('limites par catégorie : dépassement d\'abord', () {
    final statuses = categoryLimitStatuses(demo, dec, <String, double>{
      'Alimentation': 400, // 75 %
      'Transport': 150, // dépassé
      'Santé': 100, // 0 %
    });
    expect(statuses.map((s) => s.category).toList(),
        <String>['Transport', 'Alimentation', 'Santé']);
    expect(statuses.first.isOver, isTrue);
    expect(statuses.first.remainingMad, -50);
    expect(statuses[1].isWarning, isFalse);
    expect(categoryLimitStatus(demo, dec, 'Alimentation', 360).isWarning,
        isTrue);
  });

  test('mois vide : 0 sans erreur', () {
    final StatsPeriod empty = StatsPeriod(2025, 3);
    expect(monthTotal(demo, empty), 0);
    expect(dominantCategoryOf(demo, empty), isNull);
    expect(monthCategoryTotals(<Expense>[], empty), isEmpty);
  });
}
