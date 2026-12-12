/// Une dépense saisie par l'utilisateur.
/// [id] vient du provider (mémoire) ou de SQLite (colonne partagée) ;
/// [fromMap]/[toMap] servent à `lib/data/database_helper.dart`.
/// Le `user_id` est porté par la requête SQL, jamais par l'objet.
class Expense {
  final int? id;

  final String description;
  final double amountMad;
  final DateTime date;
  final String category;

  const Expense({
    this.id,
    required this.description,
    required this.amountMad,
    required this.date,
    required this.category,
  });

  /// Ligne SQLite -> objet Dart.
  factory Expense.fromMap(Map<String, dynamic> map) => Expense(
        id: map['id'] as int?,
        description: map['description'] as String,
        amountMad: (map['amount_mad'] as num).toDouble(),
        date: DateTime.parse(map['date'] as String),
        category: map['category'] as String,
      );

  /// Objet Dart -> ligne SQLite.
  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'description': description,
        'amount_mad': amountMad,
        'date': '${date.year}-${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}',
        'category': category,
      };
}
