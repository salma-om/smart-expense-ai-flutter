/// Libellés des écarts de l'écran Statistiques.
library;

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
