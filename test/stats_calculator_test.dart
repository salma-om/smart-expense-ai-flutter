import 'package:flutter_test/flutter_test.dart';

import 'package:smartexpense_dashboard/models/category_total.dart';
import 'package:smartexpense_dashboard/models/expense.dart';
import 'package:smartexpense_dashboard/models/stats_models.dart';
import 'package:smartexpense_dashboard/providers/expense_provider.dart';
import 'package:smartexpense_dashboard/services/stats_calculator.dart';

/// Tests de la logique des statistiques (spec technique, section 8).
void main() {
  final StatsPeriod nov = StatsPeriod(2026, 11);
  final StatsPeriod dec = StatsPeriod(2026, 12);

  Expense e(double amount, String category, DateTime date) => Expense(
    description: 'démo',
    amountMad: amount,
    date: date,
    category: category,
  );

  int sumCents(List<CategoryTotal> totals) =>
      totals.fold<int>(0, (int s, CategoryTotal t) => s + toCents(t.amountMad));

  group('StatsPeriod', () {
    test('bornes du mois et passage d\'année', () {
      expect(dec.start, DateTime(2026, 12, 1));
      expect(dec.endExclusive, DateTime(2027, 1, 1));
      expect(StatsPeriod(2027, 1).previous, dec);
      expect(StatsPeriod.fromKey('2026-12'), dec);
      expect(dec.key, '2026-12');
    });
  });

  group('1. somme des catégories = total général', () {
    final Map<String, List<Expense>> datasets = <String, List<Expense>>{
      'une seule dépense': <Expense>[
        e(42.5, 'Transport', DateTime(2026, 12, 3)),
      ],
      'centimes délicats': <Expense>[
        e(0.1, 'Alimentation', DateTime(2026, 12, 1)),
        e(0.2, 'Alimentation', DateTime(2026, 12, 2)),
        e(10.01, 'Études', DateTime(2026, 12, 3)),
        e(1250, 'Logement & charges', DateTime(2026, 12, 4)),
      ],
      'trois tiers': <Expense>[
        e(10, 'A', DateTime(2026, 12, 5)),
        e(10, 'B', DateTime(2026, 12, 5)),
        e(10, 'C', DateTime(2026, 12, 5)),
      ],
    };

    datasets.forEach((String name, List<Expense> data) {
      test(name, () {
        final List<CategoryTotal> totals = totalsByCategory(data);
        expect(sumCents(totals), toCents(totalOf(data)));
        final int percentSum = totals.fold<int>(
          0,
          (int s, CategoryTotal t) => s + t.percent,
        );
        expect(percentSum, 100);
      });
    });

    test('même résultat que ExpenseProvider.byCategory (hors égalités)', () {
      final List<Expense> data = datasets['centimes délicats']!;
      final ExpenseProvider provider = ExpenseProvider();
      data.forEach(provider.add);
      final List<CategoryTotal> fromProvider = provider.byCategory('2026-12');
      final List<CategoryTotal> fromCalc = totalsByCategory(data);
      expect(
        fromCalc.map((CategoryTotal t) => t.category),
        fromProvider.map((CategoryTotal t) => t.category),
      );
      expect(
        fromCalc.map((CategoryTotal t) => t.percent),
        fromProvider.map((CategoryTotal t) => t.percent),
      );
    });
  });

  test('2. ajouter une dépense modifie les totaux', () {
    final List<Expense> data = <Expense>[
      e(100, 'Transport', DateTime(2026, 12, 2)),
    ];
    expect(totalOf(filterByPeriod(data, dec)), 100);
    data.add(e(50, 'Alimentation', DateTime(2026, 12, 10)));
    final List<Expense> inDec = filterByPeriod(data, dec);
    expect(totalOf(inDec), 150);
    expect(
      totalsByCategory(inDec).map((CategoryTotal t) => t.category),
      <String>['Transport', 'Alimentation'],
    );
  });

  test('3. période vide : totaux à 0, aucune exception', () {
    final List<Expense> empty = filterByPeriod(<Expense>[], dec);
    expect(totalOf(empty), 0);
    expect(totalsByCategory(empty), isEmpty);
    final PeriodComparison c = comparePeriods(<Expense>[], nov, dec);
    expect(c.totalA, 0);
    expect(c.totalB, 0);
    expect(c.deltaMad, 0);
    expect(c.deltaPct, isNull);
    expect(c.byCategory, isEmpty);
  });

  test('4. frontières : le 1er du mois suivant à 00:00 est exclu', () {
    final List<Expense> data = <Expense>[
      e(1, 'X', DateTime(2026, 12, 1)), // 1er à 00:00 : inclus
      e(2, 'X', DateTime(2026, 12, 31, 23, 59, 59)), // dernière seconde
      e(4, 'X', DateTime(2027, 1, 1)), // mois suivant : exclu
      e(8, 'X', DateTime(2026, 11, 30, 23, 59, 59)), // mois précédent
    ];
    expect(totalOf(filterByPeriod(data, dec)), 3);
  });

  group('comparaison', () {
    test('5. catégorie présente d\'un seul côté', () {
      final List<Expense> data = <Expense>[
        e(200, 'Transport', DateTime(2026, 11, 5)),
        e(100, 'Loisirs & sorties', DateTime(2026, 11, 6)),
        e(260, 'Transport', DateTime(2026, 12, 5)),
        e(80, 'Santé', DateTime(2026, 12, 7)),
      ];
      final PeriodComparison c = comparePeriods(data, nov, dec);
      expect(c.totalA, 300);
      expect(c.totalB, 340);
      expect(c.deltaMad, 40);
      expect(c.deltaPct, closeTo(13.333, 0.001));

      final Map<String, CategoryDelta> byName = <String, CategoryDelta>{
        for (final CategoryDelta d in c.byCategory) d.category: d,
      };
      expect(byName['Transport']!.deltaPct, closeTo(30, 1e-9));
      expect(byName['Loisirs & sorties']!.b, 0);
      expect(byName['Loisirs & sorties']!.deltaMad, -100);
      expect(byName['Loisirs & sorties']!.deltaPct, -100);
      expect(byName['Santé']!.a, 0);
      expect(byName['Santé']!.deltaMad, 80);

      // Cohérence : la somme des écarts égale l'écart global.
      final int sum = c.byCategory.fold<int>(
        0,
        (int s, CategoryDelta d) => s + toCents(d.deltaMad),
      );
      expect(sum, toCents(c.deltaMad));
    });

    test('6. référence à 0 : deltaPct == null', () {
      final PeriodComparison c = comparePeriods(
        <Expense>[e(50, 'Transport', DateTime(2026, 12, 1))],
        nov,
        dec,
      );
      expect(c.deltaPct, isNull);
      expect(c.byCategory.single.deltaPct, isNull);
      expect(c.deltaMad, 50);
    });
  });

  test('7. tri stable : à total égal, ordre alphabétique', () {
    final List<Expense> data = <Expense>[
      e(10, 'Transport', DateTime(2026, 12, 1)),
      e(10, 'Alimentation', DateTime(2026, 12, 1)),
      e(30, 'Études', DateTime(2026, 12, 1)),
      e(10, 'Santé', DateTime(2026, 12, 1)),
    ];
    final List<String> expected = <String>[
      'Études',
      'Alimentation',
      'Santé',
      'Transport',
    ];
    expect(
      totalsByCategory(data).map((CategoryTotal t) => t.category),
      expected,
    );
    expect(
      totalsByCategory(data.reversed.toList())
          .map((CategoryTotal t) => t.category),
      expected,
    );
  });

  test('catégorie vide ou espaces -> « Non classée »', () {
    final List<CategoryTotal> totals = totalsByCategory(<Expense>[
      e(5, '', DateTime(2026, 12, 1)),
      e(7, '   ', DateTime(2026, 12, 2)),
    ]);
    expect(totals.single.category, kUnclassifiedCategory);
    expect(totals.single.category, ExpenseProvider.unclassifiedCategory);
    expect(totals.single.amountMad, 12);
  });

  group('bonus : synthèse, détail, budget', () {
    test('plus grosse dépense : à montant égal, la plus récente', () {
      expect(largestExpense(<Expense>[]), isNull);
      final Expense old = e(90, 'A', DateTime(2026, 12, 1));
      final Expense recent = e(90, 'B', DateTime(2026, 12, 9));
      final Expense small = e(10, 'C', DateTime(2026, 12, 20));
      expect(largestExpense(<Expense>[old, small, recent]), recent);
    });

    test('dépenses d\'une catégorie, plus récentes d\'abord', () {
      final Expense a = e(1, 'Transport', DateTime(2026, 12, 2));
      final Expense b = e(2, 'Transport', DateTime(2026, 12, 8));
      final Expense blank = e(3, ' ', DateTime(2026, 12, 3));
      final List<Expense> data = <Expense>[a, blank, b];
      expect(expensesInCategory(data, 'Transport'), <Expense>[b, a]);
      expect(expensesInCategory(data, kUnclassifiedCategory), <Expense>[blank]);
    });

    test('budget : ratio et dépassement', () {
      expect(budgetRatio(50, 200), 0.25);
      expect(budgetRatio(50, 0), isNull);
      expect(isOverBudget(200, 200), isFalse);
      expect(isOverBudget(200.01, 200), isTrue);
      expect(isOverBudget(10, 0), isTrue);
      expect(isOverBudget(0, 0), isFalse);
      expect(remainingBudget(50, 200), 150);
      expect(remainingBudget(200, 200), 0);
      expect(remainingBudget(200.01, 200), -0.01);
      expect(remainingBudget(0.1 + 0.2, 1), 0.7);
    });
  });

  test('8. un autre compte ne voit pas les dépenses du précédent', () async {
    // Le filtre par user_id est fait en SQL ; ici on vérifie que la
    // mémoire du provider est bien vidée au changement de compte.
    final ExpenseProvider provider = ExpenseProvider();
    await provider.loadForUser(1);
    provider.add(e(99, 'Transport', DateTime(2026, 12, 3)));
    expect(totalOf(filterByPeriod(provider.allExpenses, dec)), 99);

    provider.clear(); // déconnexion
    await provider.loadForUser(2);
    expect(filterByPeriod(provider.allExpenses, dec), isEmpty);
  });
}
