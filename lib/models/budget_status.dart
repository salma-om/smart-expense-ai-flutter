/// Statut du budget d'un mois, calculé par le provider.
/// Utilisé pour les couleurs (vert / orange / rouge) et le bandeau d'alerte.
enum BudgetStatus {
  /// Aucun budget enregistré pour le mois.
  noBudget,

  /// Budget respecté, sous 80 % consommé.
  safe,

  /// Entre 80 % et 100 % consommé : vigilance.
  warning,

  /// Budget dépassé (strictement au-dessus de 100 %).
  over,
}
