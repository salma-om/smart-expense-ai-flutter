
library;

import '../models/category_total.dart';
import '../models/expense.dart';
import '../models/stats_models.dart';

const String kUnclassifiedCategory = 'Non classée';

/// Catégorie affichée : vide ou espaces -> « Non classée ».
String normalizeCategory(String raw) {
  final String value = raw.trim();
  return value.isEmpty ? kUnclassifiedCategory : value;
}

/// Montant en centimes : comparaisons et sommes sans erreur d'arrondi.
int toCents(double mad) => (mad * 100).round();

/// Dépenses dont la date est dans [p] (fin de mois exclue).
List<Expense> filterByPeriod(List<Expense> all, StatsPeriod p) =>
    all.where((Expense e) => p.contains(e.date)).toList();

/// Somme des montants en MAD (additionnée en centimes).
double totalOf(List<Expense> expenses) =>
    expenses.fold<int>(0, (int sum, Expense e) => sum + toCents(e.amountMad)) /
    100;

List<CategoryTotal> totalsByCategory(List<Expense> expenses) {
  final Map<String, int> cents = _centsByCategory(expenses);
  final int grand = cents.values.fold<int>(0, (int s, int v) => s + v);

  final List<String> names = cents.keys.toList()
    ..sort((String x, String y) => _byAmountThenName(x, y, cents));
  final List<int> percents = _integerPercents(
    names.map((String n) => cents[n]!).toList(),
    grand,
  );

  return List<CategoryTotal>.unmodifiable(<CategoryTotal>[
    for (int i = 0; i < names.length; i++)
      CategoryTotal(
        category: names[i],
        amountMad: cents[names[i]]! / 100,
        share: grand == 0 ? 0 : cents[names[i]]! / grand,
        percent: percents[i],
      ),
  ]);
}

PeriodComparison comparePeriods(
  List<Expense> all,
  StatsPeriod a,
  StatsPeriod b,
) {
  final Map<String, int> centsA = _centsByCategory(filterByPeriod(all, a));
  final Map<String, int> centsB = _centsByCategory(filterByPeriod(all, b));
  final List<String> names = <String>{...centsA.keys, ...centsB.keys}.toList()
    ..sort((String x, String y) {
      final int byB = (centsB[y] ?? 0).compareTo(centsB[x] ?? 0);
      if (byB != 0) return byB;
      return _byAmountThenName(x, y, centsA);
    });

  final int totalA = centsA.values.fold<int>(0, (int s, int v) => s + v);
  final int totalB = centsB.values.fold<int>(0, (int s, int v) => s + v);

  return PeriodComparison(
    totalA: totalA / 100,
    totalB: totalB / 100,
    deltaMad: (totalB - totalA) / 100,
    deltaPct: _pct(totalA, totalB),
    byCategory: List<CategoryDelta>.unmodifiable(<CategoryDelta>[
      for (final String name in names)
        _delta(name, centsA[name] ?? 0, centsB[name] ?? 0),
    ]),
  );
}

/// Dépenses de [category] (après normalisation), plus récentes d'abord.
List<Expense> expensesInCategory(List<Expense> expenses, String category) =>
    expenses
        .where((Expense e) => normalizeCategory(e.category) == category)
        .toList()
      ..sort((Expense x, Expense y) => y.date.compareTo(x.date));

/// Plus grosse dépense (la plus récente à montant égal), null si aucune.
Expense? largestExpense(List<Expense> expenses) {
  Expense? best;
  for (final Expense e in expenses) {
    if (best == null) {
      best = e;
      continue;
    }
    final int byAmount = toCents(e.amountMad)
        .compareTo(toCents(best.amountMad));
    if (byAmount > 0 || (byAmount == 0 && e.date.isAfter(best.date))) best = e;
  }
  return best;
}

/// Part du budget consommée (1 = 100 %), null si le budget vaut 0.
double? budgetRatio(double spent, double budget) =>
    toCents(budget) <= 0 ? null : toCents(spent) / toCents(budget);

/// Vrai si [spent] dépasse [budget] (un budget à 0 avec des dépenses aussi).
bool isOverBudget(double spent, double budget) =>
    toCents(spent) > toCents(budget);

/// Budget restant = budget - dépensé (négatif en cas de dépassement).
double remainingBudget(double spent, double budget) =>
    (toCents(budget) - toCents(spent)) / 100;

// ---------------------------------------------------------------------------
// Interne
// ---------------------------------------------------------------------------

Map<String, int> _centsByCategory(List<Expense> expenses) {
  final Map<String, int> cents = <String, int>{};
  for (final Expense e in expenses) {
    final String category = normalizeCategory(e.category);
    cents[category] = (cents[category] ?? 0) + toCents(e.amountMad);
  }
  return cents;
}

/// Montant décroissant dans [cents], puis nom alphabétique.
int _byAmountThenName(String x, String y, Map<String, int> cents) {
  final int byAmount = (cents[y] ?? 0).compareTo(cents[x] ?? 0);
  return byAmount != 0 ? byAmount : x.compareTo(y);
}

CategoryDelta _delta(String category, int a, int b) => CategoryDelta(
  category: category,
  a: a / 100,
  b: b / 100,
  deltaMad: (b - a) / 100,
  deltaPct: _pct(a, b),
);

double? _pct(int a, int b) => a == 0 ? null : (b - a) / a * 100;


List<int> _integerPercents(List<int> amounts, int total) {
  if (total == 0) return List<int>.filled(amounts.length, 0);
  final List<int> percents = amounts.map((int v) => v * 100 ~/ total).toList();
  final List<int> order = List<int>.generate(amounts.length, (int i) => i)
    ..sort((int i, int j) {
      final int byRest = (amounts[j] * 100 % total).compareTo(
        amounts[i] * 100 % total,
      );
      return byRest != 0 ? byRest : amounts[j].compareTo(amounts[i]);
    });
  int missing = 100 - percents.fold<int>(0, (int s, int v) => s + v);
  for (int k = 0; missing > 0; k++, missing--) {
    percents[order[k % order.length]]++;
  }
  return percents;
}
