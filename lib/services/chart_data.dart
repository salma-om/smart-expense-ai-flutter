/// Données des graphiques de l'écran Statistiques : fonctions PURES,
/// sans Flutter ni fl_chart.
library;

import '../models/category_total.dart';
import '../models/expense.dart';
import '../models/stats_models.dart';
import 'stats_calculator.dart';

/// Libellé de la part qui regroupe les plus petites catégories.
/// Distinct de la catégorie « Autres » proposée dans le formulaire.
const String kGroupedSliceLabel = 'Autres catégories';

/// Parts de l'anneau : les [maxSlices] - 1 plus grosses catégories, puis
/// une part qui regroupe le reste s'il y a plus de [maxSlices] catégories.
/// La somme des parts est égale au total des [totals].
List<DonutSlice> donutSlices(List<CategoryTotal> totals, {int maxSlices = 6}) {
  assert(maxSlices >= 2, 'il faut au moins deux parts');
  final int grand = totals.fold<int>(
    0,
    (int s, CategoryTotal t) => s + toCents(t.amountMad),
  );
  if (grand == 0) return const <DonutSlice>[];

  DonutSlice slice(String label, int cents, {bool isGroup = false}) =>
      DonutSlice(
        label: label,
        amountMad: cents / 100,
        share: cents / grand,
        isGroup: isGroup,
      );

  final bool grouped = totals.length > maxSlices;
  final int kept = grouped ? maxSlices - 1 : totals.length;
  final List<DonutSlice> slices = <DonutSlice>[
    for (final CategoryTotal t in totals.take(kept))
      slice(t.category, toCents(t.amountMad)),
  ];
  if (grouped) {
    final int rest = totals
        .skip(kept)
        .fold<int>(0, (int s, CategoryTotal t) => s + toCents(t.amountMad));
    slices.add(slice(kGroupedSliceLabel, rest, isGroup: true));
  }
  return List<DonutSlice>.unmodifiable(slices);
}

/// Les [months] mois qui finissent par [end] (inclus), du plus ancien au
/// plus récent.
List<StatsPeriod> trailingPeriods(StatsPeriod end, int months) => <StatsPeriod>[
  for (int i = months - 1; i >= 0; i--)
    StatsPeriod.of(DateTime(end.year, end.month - i)),
];

/// Total de [category] pour chacun des [months] mois finissant par [end].
/// Un mois sans dépense de cette catégorie vaut 0.
List<TrendPoint> categoryTrend(
  List<Expense> all,
  String category,
  StatsPeriod end, {
  int months = 6,
}) {
  final List<Expense> ofCategory = expensesInCategory(all, category);
  return List<TrendPoint>.unmodifiable(<TrendPoint>[
    for (final StatsPeriod p in trailingPeriods(end, months))
      TrendPoint(period: p, totalMad: totalOf(filterByPeriod(ofCategory, p))),
  ]);
}

/// Catégories qui ont au moins une dépense sur les [months] mois finissant
/// par [end], de la plus coûteuse à la moins coûteuse (choix de la courbe).
List<String> trendCategories(
  List<Expense> all,
  StatsPeriod end, {
  int months = 6,
}) {
  final List<StatsPeriod> periods = trailingPeriods(end, months);
  final StatsPeriod first = periods.first;
  final List<Expense> inWindow = all
      .where(
        (Expense e) =>
            !e.date.isBefore(first.start) && e.date.isBefore(end.endExclusive),
      )
      .toList();
  return totalsByCategory(inWindow)
      .map((CategoryTotal t) => t.category)
      .toList(growable: false);
}
