/// Libellés de l'écran Statistiques : écarts et observations.
library;

import '../services/stats_insights.dart';
import 'dashboard_helpers.dart';

/// Écart en MAD signé : « +40,00 MAD », « -100,00 MAD », « 0,00 MAD ».
String deltaMadLabel(double delta) {
  final String body = DashboardHelpers.formatMad(delta);
  return delta > 0.004 ? '+$body' : body;
}

/// Écart en % arrondi : « +13 % », « -100 % », « 0 % ».
/// Référence à 0 ([pct] null) : « nouveau » s'il y a une dépense après,
/// sinon « — ».
String deltaPctLabel(double? pct, {required double compared}) {
  if (pct == null) return compared > 0.004 ? 'nouveau' : '—';
  final int rounded = pct.round();
  return rounded > 0 ? '+$rounded %' : '$rounded %';
}

/// Phrase d'une observation, construite uniquement à partir de sa règle
/// et de ses valeurs. [referenceLabel] : mois de référence, « Novembre 2026 ».
String observationText(Observation o, {required String referenceLabel}) {
  final int pct = (o.deltaPct ?? 0).abs().round();
  final String amount = DashboardHelpers.formatMad((o.amountMad ?? 0).abs());
  return switch (o.rule) {
    ObservationRule.totalUp =>
      'Vos dépenses ont augmenté de $pct % par rapport à '
          '$referenceLabel (+$amount).',
    ObservationRule.totalDown =>
      'Vos dépenses ont baissé de $pct % par rapport à '
          '$referenceLabel (-$amount).',
    ObservationRule.categoryUp =>
      '${o.category} a augmenté de $pct % (+$amount).',
    ObservationRule.categoryDown =>
      '${o.category} a baissé de $pct % (-$amount).',
    ObservationRule.categoryNew =>
      'Nouvelle catégorie : ${o.category} ($amount, '
          'rien en $referenceLabel).',
    ObservationRule.dominant =>
      '${o.category} représente '
          '${DashboardHelpers.percentLabel(o.share ?? 0)} '
          'des dépenses du mois.',
  };
}
