/// Limite de dépenses d'UNE catégorie pour un mois.
///
/// Séparée du budget mensuel global (table `budgets`), qui ne change pas.
/// Créée par la planification du budget (chatbot), seulement après
/// confirmation de l'utilisateur.
class CategoryBudget {
  /// Clé « aaaa-MM », même format que le reste de l'application.
  final String month;

  /// Une catégorie de kCategories (jamais la réserve « Épargne & imprévus »).
  final String category;

  /// Limite en MAD, strictement positive.
  final double limitMad;

  const CategoryBudget({
    required this.month,
    required this.category,
    required this.limitMad,
  });

  /// Ligne SQLite (table category_budgets) -> objet.
  factory CategoryBudget.fromRow(Map<String, Object?> row) {
    final int year = row['year'] as int;
    final int month = row['month'] as int;
    return CategoryBudget(
      month: '$year-${month.toString().padLeft(2, '0')}',
      category: row['category'] as String,
      limitMad: (row['limit_mad'] as num).toDouble(),
    );
  }

  /// Année et mois séparés, pour la base de données.
  ({int year, int month}) get monthParts {
    final List<String> parts = month.split('-');
    return (year: int.parse(parts[0]), month: int.parse(parts[1]));
  }

  @override
  bool operator ==(Object other) =>
      other is CategoryBudget &&
      other.month == month &&
      other.category == category &&
      other.limitMad == limitMad;

  @override
  int get hashCode => Object.hash(month, category, limitMad);

  @override
  String toString() => 'CategoryBudget($month, $category, $limitMad)';
}
