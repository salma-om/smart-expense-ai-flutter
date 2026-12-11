<<<<<<< HEAD
/// Modèle d'une dépense.
/// Aucune logique métier ici : uniquement les données et copyWith.
class Expense {
  final String id;
  final String description;
  final double amountMad; // montant en dirhams (MAD)
  final DateTime date;
  final String category;

  const Expense({
=======
class Expense {
  final String id;
  final String description;
  final double amountMad;
  final DateTime date;
  final String category;

  Expense({
>>>>>>> origin/feature/initial-app
    required this.id,
    required this.description,
    required this.amountMad,
    required this.date,
    required this.category,
  });
<<<<<<< HEAD

  /// Retourne une copie en remplaçant uniquement les champs fournis.
  Expense copyWith({
    String? id,
    String? description,
    double? amountMad,
    DateTime? date,
    String? category,
  }) {
    return Expense(
      id: id ?? this.id,
      description: description ?? this.description,
      amountMad: amountMad ?? this.amountMad,
      date: date ?? this.date,
      category: category ?? this.category,
    );
  }

  @override
  String toString() =>
      'Expense($id, $description, $amountMad MAD, $category, $date)';
}
=======
}
>>>>>>> origin/feature/initial-app
