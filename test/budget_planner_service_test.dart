import 'package:flutter_test/flutter_test.dart';

import 'package:smartexpense_dashboard/data/categories.dart';
import 'package:smartexpense_dashboard/models/category_budget.dart';
import 'package:smartexpense_dashboard/services/budget_planner_service.dart';

/// Service de planification, testé SEUL (sans chatbot ni base).
void main() {
  const BudgetPlannerService planner = BudgetPlannerService();
  const String month = '2026-12';

  int cents(double mad) => (mad * 100).round();
  int sumCents(BudgetPlan plan) =>
      plan.lines.fold<int>(0, (int s, PlanLine l) => s + cents(l.amountMad));

  test('parts par défaut : 100 %, catégories existantes', () {
    expect(
      kDefaultPlanShares.fold<int>(0, (int s, PlanShare p) => s + p.percent),
      100,
    );
    for (final PlanShare s in kDefaultPlanShares) {
      if (s.category != null) expect(kCategories, contains(s.category));
    }
  });

  test('2000 MAD : 700 / 300 / 300 / 300 / 200 / 200', () {
    final BudgetPlan plan = planner.propose(2000, month: month).plan!;
    expect(plan.lines.map((PlanLine l) => l.amountMad).toList(),
        <double>[700, 300, 300, 300, 200, 200]);
    expect(plan.month, month);
    expect(plan.isValid, isTrue);
  });

  group('[obligatoire] somme des parts = budget (100 %)', () {
    for (final double budget in <double>[2000, 1999.99, 1, 0.05, 1234.56, 100000]) {
      test('$budget MAD', () {
        final BudgetPlan plan = planner.propose(budget, month: month).plan!;
        expect(plan.totalPercent, 100);
        expect(sumCents(plan), cents(budget));
        expect(plan.allocatedMad, plan.totalMad);
      });
    }
  });

  group('[obligatoire] budget nul ou négatif refusé avec un message clair', () {
    for (final double? bad in <double?>[0, -500, 0.001, null, double.nan]) {
      test('$bad', () {
        final PlanResult r = planner.propose(bad, month: month);
        expect(r.isOk, isFalse);
        expect(r.plan, isNull);
        expect(r.error, isNotEmpty);
      });
    }
    test('message pour un montant négatif', () {
      expect(
        planner.propose(-500, month: month).error,
        'Le budget doit être un montant positif, par exemple 2000 MAD.',
      );
    });
  });

  test('plafond de 100 000 MAD', () {
    expect(planner.propose(100000, month: month).isOk, isTrue);
    expect(planner.propose(100000.01, month: month).error, contains('100 000'));
  });

  test('ajustement ±5 % borné, total recalculé', () {
    final BudgetPlan plan = planner.propose(2000, month: month).plan!;
    final BudgetPlan more = planner.adjust(plan, 1, BudgetPlannerService.step);
    expect(more.lines[1].percent, 20);
    expect(more.lines[1].amountMad, 400);
    expect(more.totalPercent, 105);
    expect(more.isValid, isFalse);

    // Retour à 100 % en retirant 5 points ailleurs : à nouveau valide.
    final BudgetPlan back = planner.adjust(more, 0, -5);
    expect(back.isValid, isTrue);
    expect(sumCents(back), cents(2000));

    // Bornes 0 et 100.
    BudgetPlan p = plan;
    for (int i = 0; i < 5; i++) {
      p = planner.adjust(p, 4, -5);
    }
    expect(p.lines[4].percent, 0);
    for (int i = 0; i < 30; i++) {
      p = planner.adjust(p, 0, 5);
    }
    expect(p.lines[0].percent, 100);
    // Le plan d'origine n'a pas changé (immuable).
    expect(plan.lines[1].percent, 15);
  });

  test('réserve à 0 % : le reste d\'arrondi va à la plus grosse ligne', () {
    BudgetPlan plan = planner.propose(1999.99, month: month).plan!;
    plan = planner.adjust(plan, 5, -10); // réserve 0 %
    plan = planner.adjust(plan, 0, 10); // alimentation 45 %
    expect(plan.isValid, isTrue);
    expect(sumCents(plan), cents(1999.99));
  });

  test('conversion en CategoryBudget : sans réserve ni ligne à 0 %', () {
    BudgetPlan plan = planner.propose(2000, month: month).plan!;
    plan = planner.adjust(plan, 4, -10); // loisirs 0 %
    plan = planner.adjust(plan, 5, 10); // réserve 20 %
    final List<CategoryBudget> limits = planner.toCategoryBudgets(plan);
    expect(limits, <CategoryBudget>[
      const CategoryBudget(month: month, category: 'Alimentation', limitMad: 700),
      const CategoryBudget(month: month, category: 'Transport', limitMad: 300),
      const CategoryBudget(month: month, category: 'Études', limitMad: 300),
      const CategoryBudget(
        month: month,
        category: 'Logement & charges',
        limitMad: 300,
      ),
    ]);
  });

  test('plan à 95 % : conversion refusée', () {
    final BudgetPlan plan = planner.adjust(
      planner.propose(2000, month: month).plan!,
      0,
      -5,
    );
    expect(plan.totalPercent, 95);
    expect(() => planner.toCategoryBudgets(plan), throwsArgumentError);
  });

  test('CategoryBudget : ligne SQLite <-> objet', () {
    final CategoryBudget b = CategoryBudget.fromRow(<String, Object?>{
      'year': 2027,
      'month': 1,
      'category': 'Transport',
      'limit_mad': 300,
    });
    expect(b.month, '2027-01');
    expect(b.monthParts, (year: 2027, month: 1));
    expect(b.limitMad, 300.0);
  });
}
