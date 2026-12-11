/// Agrégat d'une catégorie pour un mois donné.
/// Calculé exclusivement par le provider : les widgets ne font aucun calcul.
class CategoryTotal {
  /// Nom de la catégorie (ex. « Alimentation »).
  final String category;

  /// Montant total dépensé dans cette catégorie.
  final double amountMad;

  /// Part dans le total des dépenses du mois, entre 0 et 1.
  final double share;

  const CategoryTotal({
    required this.category,
    required this.amountMad,
    required this.share,
  });
}
