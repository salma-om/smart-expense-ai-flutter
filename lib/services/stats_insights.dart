/// Observations de l'écran Statistiques, produites par des RÈGLES LOCALES
/// fixes (aucun modèle d'IA). Chaque observation vient d'une règle
/// ci-dessous ; l'interface l'affiche avec l'étiquette « simulation locale ».
/// Fonctions pures : aucun import Flutter ni SQLite.
library;

import '../models/category_total.dart';
import '../models/stats_models.dart';
import 'stats_calculator.dart';

/// Règle qui a produit l'observation.
enum ObservationRule {
  /// Total du mois en hausse d'au moins [kTotalChangePct] %.
  totalUp,

  /// Total du mois en baisse d'au moins [kTotalChangePct] %.
  totalDown,

  /// Catégorie en hausse d'au moins [kCategoryChangePct] % et
  /// [kCategoryMinDeltaMad] MAD.
  categoryUp,

  /// Catégorie absente du mois de référence, au moins
  /// [kCategoryMinDeltaMad] MAD ce mois-ci.
  categoryNew,

  /// Catégorie en baisse d'au moins [kCategoryChangePct] % et
  /// [kCategoryMinDeltaMad] MAD.
  categoryDown,

  /// Une catégorie représente au moins [kDominantShare] du mois.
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

/// Applique les règles, dans cet ordre de priorité : total, hausses
/// (la plus forte d'abord), nouvelles catégories, baisses, dominante.
/// [comparison] compare le mois de référence (A) au mois affiché (B) ;
/// [monthTotals] sont les totaux par catégorie du mois affiché.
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
