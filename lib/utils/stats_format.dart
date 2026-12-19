library;

import '../services/stats_insights.dart';
import 'dashboard_helpers.dart';

String deltaMadLabel(double delta) {
  final String body = DashboardHelpers.formatMad(delta);
  return delta > 0.004 ? '+$body' : body;
}


String deltaPctLabel(double? pct, {required double compared}) {
  if (pct == null) return compared > 0.004 ? 'nouveau' : '—';
  final int rounded = pct.round();
  return rounded > 0 ? '+$rounded %' : '$rounded %';
}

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
