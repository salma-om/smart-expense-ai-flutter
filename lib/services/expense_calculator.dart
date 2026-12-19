/// Calculs partagés entre l'écran Statistiques, le tableau de bord et le
/// chatbot local.
///
/// Ce fichier ne contient AUCUNE formule : chaque fonction appelle
/// `stats_calculator.dart`, celui qu'utilise déjà l'écran Statistiques.
/// Le chatbot donne donc forcément les mêmes chiffres que l'écran.
/// Fonctions pures : aucun import Flutter ni SQLite.
library;

import '../models/category_total.dart';
import '../models/expense.dart';
import '../models/stats_models.dart';
import 'stats_calculator.dart';

/// Dépenses du mois [period].
List<Expense> expensesOfMonth(List<Expense> all, StatsPeriod period) =>
    filterByPeriod(all, period);

/// Total dépensé pendant le mois [period] (même calcul que Statistiques).
double monthTotal(List<Expense> all, StatsPeriod period) =>
    totalOf(filterByPeriod(all, period));

/// Totaux par catégorie du mois, triés du plus grand au plus petit.
List<CategoryTotal> monthCategoryTotals(List<Expense> all, StatsPeriod period) =>
    totalsByCategory(filterByPeriod(all, period));

/// Total de [category] pendant le mois, ou null si aucune dépense.
CategoryTotal? categoryTotalOf(
  List<Expense> all,
  StatsPeriod period,
  String category,
) {
  for (final CategoryTotal total in monthCategoryTotals(all, period)) {
    if (total.category == category) return total;
  }
  return null;
}

/// Nombre de dépenses du mois, éventuellement limitées à [category].
int expenseCountOf(List<Expense> all, StatsPeriod period, {String? category}) {
  final List<Expense> inMonth = filterByPeriod(all, period);
  return category == null
      ? inMonth.length
      : expensesInCategory(inMonth, category).length;
}

/// Catégorie qui pèse le plus dans le mois, ou null si aucune dépense.
CategoryTotal? dominantCategoryOf(List<Expense> all, StatsPeriod period) {
  final List<CategoryTotal> totals = monthCategoryTotals(all, period);
  return totals.isEmpty ? null : totals.first;
}

/// Compare le mois [period] au mois précédent (référence = mois précédent).
PeriodComparison compareWithPrevious(List<Expense> all, StatsPeriod period) =>
    comparePeriods(all, period.previous, period);

/// État du budget mensuel, comme sur la jauge de l'écran Statistiques.
class BudgetSnapshot {
  final double spent;
  final double budget;
  final double remaining;
  final bool isOver;

  /// Part consommée (1 = 100 %), null si le budget vaut 0.
  final double? ratio;

  const BudgetSnapshot({
    required this.spent,
    required this.budget,
    required this.remaining,
    required this.isOver,
    required this.ratio,
  });
}

BudgetSnapshot budgetSnapshot(
  List<Expense> all,
  StatsPeriod period,
  double budget,
) {
  final double spent = monthTotal(all, period);
  return BudgetSnapshot(
    spent: spent,
    budget: budget,
    remaining: remainingBudget(spent, budget),
    isOver: isOverBudget(spent, budget),
    ratio: budgetRatio(spent, budget),
  );
}

/// État de la limite d'une catégorie pour un mois.
class CategoryLimitStatus {
  final String category;
  final double limitMad;
  final double spentMad;
  final double remainingMad;
  final bool isOver;

  /// Part de la limite consommée (1 = 100 %), null si la limite vaut 0.
  final double? ratio;

  const CategoryLimitStatus({
    required this.category,
    required this.limitMad,
    required this.spentMad,
    required this.remainingMad,
    required this.isOver,
    required this.ratio,
  });

  /// Vrai à partir de 80 % de la limite (même seuil que le budget mensuel).
  bool get isWarning => !isOver && (ratio ?? 0) >= 0.8;
}

CategoryLimitStatus categoryLimitStatus(
  List<Expense> all,
  StatsPeriod period,
  String category,
  double limitMad,
) {
  final double spent = categoryTotalOf(all, period, category)?.amountMad ?? 0;
  return CategoryLimitStatus(
    category: category,
    limitMad: limitMad,
    spentMad: spent,
    remainingMad: remainingBudget(spent, limitMad),
    isOver: isOverBudget(spent, limitMad),
    ratio: budgetRatio(spent, limitMad),
  );
}

/// États de toutes les limites du mois ([limits] : catégorie -> limite).
/// Les dépassements d'abord, puis par part consommée décroissante.
List<CategoryLimitStatus> categoryLimitStatuses(
  List<Expense> all,
  StatsPeriod period,
  Map<String, double> limits,
) {
  final List<CategoryLimitStatus> result = <CategoryLimitStatus>[
    for (final MapEntry<String, double> e in limits.entries)
      categoryLimitStatus(all, period, e.key, e.value),
  ]..sort((CategoryLimitStatus a, CategoryLimitStatus b) {
      if (a.isOver != b.isOver) return a.isOver ? -1 : 1;
      final int byRatio = (b.ratio ?? 0).compareTo(a.ratio ?? 0);
      return byRatio != 0 ? byRatio : a.category.compareTo(b.category);
    });
  return List<CategoryLimitStatus>.unmodifiable(result);
}
