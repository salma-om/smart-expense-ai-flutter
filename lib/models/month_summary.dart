/// Résumé d'un mois, pré-calculé par le provider pour le graphique.
/// Les widgets ne font que l'afficher : aucune division ni somme côté UI.
class MonthSummary {
  /// Clé du mois, au format « 2026-12 ».
  final String monthKey;

  /// Total dépensé sur le mois.
  final double spent;

  /// Budget du mois (0 si non défini).
  final double budget;

  /// Part du budget consommée, entre 0 et 1 (peut dépasser 1).
  final double ratio;

  const MonthSummary({
    required this.monthKey,
    required this.spent,
    required this.budget,
    required this.ratio,
  });
}
