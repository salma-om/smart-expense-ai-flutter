
library;

import '../models/category_total.dart';
import '../models/stats_models.dart';
import 'stats_calculator.dart';

enum ObservationRule {
  totalUp,
  totalDown,
  categoryUp,
  categoryNew,
  categoryDown,
  dominant,
}

/// Seuils des règles.
const double kTotalChangePct = 10;
const double kCategoryChangePct = 20;
const double kCategoryMinDeltaMad = 50;
const double kDominantShare = 0.5;

/// Nombre maximum d'observations affichées.
const int kMaxObservations = 4;

/// Une observation : la règle et les valeurs qui l'ont déclenchée.
class Observation {
  final ObservationRule rule;

  /// Catégorie concernée, null pour les règles sur le total.
  final String? category;

  /// Écart en % (règles de hausse et de baisse).
  final double? deltaPct;

  /// Écart en MAD, ou montant du mois pour [ObservationRule.categoryNew].
  final double? amountMad;

  /// Part du mois (règle [ObservationRule.dominant]), entre 0 et 1.
  final double? share;

  const Observation({
    required this.rule,
    this.category,
    this.deltaPct,
    this.amountMad,
    this.share,
  });
}


List<Observation> buildObservations(
  PeriodComparison comparison,
  List<CategoryTotal> monthTotals,
) {
  final List<Observation> result = <Observation>[];

  final double? totalPct = comparison.deltaPct;
  if (totalPct != null && totalPct >= kTotalChangePct) {
    result.add(
      Observation(
        rule: ObservationRule.totalUp,
        deltaPct: totalPct,
        amountMad: comparison.deltaMad,
      ),
    );
  } else if (totalPct != null && totalPct <= -kTotalChangePct) {
    result.add(
      Observation(
        rule: ObservationRule.totalDown,
        deltaPct: totalPct,
        amountMad: comparison.deltaMad,
      ),
    );
  }

  final List<CategoryDelta> ups = <CategoryDelta>[];
  final List<CategoryDelta> news = <CategoryDelta>[];
  final List<CategoryDelta> downs = <CategoryDelta>[];
  for (final CategoryDelta d in comparison.byCategory) {
    final bool bigEnough =
        toCents(d.deltaMad.abs()) >= toCents(kCategoryMinDeltaMad);
    if (!bigEnough) continue;
    final double? pct = d.deltaPct;
    if (pct == null) {
      news.add(d);
    } else if (pct >= kCategoryChangePct) {
      ups.add(d);
    } else if (pct <= -kCategoryChangePct) {
      downs.add(d);
    }
  }
  int byAbsDelta(CategoryDelta x, CategoryDelta y) {
    final int c = toCents(y.deltaMad.abs())
        .compareTo(toCents(x.deltaMad.abs()));
    return c != 0 ? c : x.category.compareTo(y.category);
  }

  ups.sort(byAbsDelta);
  news.sort(byAbsDelta);
  downs.sort(byAbsDelta);

  for (final CategoryDelta d in ups) {
    result.add(
      Observation(
        rule: ObservationRule.categoryUp,
        category: d.category,
        deltaPct: d.deltaPct,
        amountMad: d.deltaMad,
      ),
    );
  }
  for (final CategoryDelta d in news) {
    result.add(
      Observation(
        rule: ObservationRule.categoryNew,
        category: d.category,
        amountMad: d.b,
      ),
    );
  }
  for (final CategoryDelta d in downs) {
    result.add(
      Observation(
        rule: ObservationRule.categoryDown,
        category: d.category,
        deltaPct: d.deltaPct,
        amountMad: d.deltaMad,
      ),
    );
  }

  if (monthTotals.isNotEmpty && monthTotals.first.share >= kDominantShare) {
    result.add(
      Observation(
        rule: ObservationRule.dominant,
        category: monthTotals.first.category,
        share: monthTotals.first.share,
      ),
    );
  }

  return List<Observation>.unmodifiable(result.take(kMaxObservations));
}
