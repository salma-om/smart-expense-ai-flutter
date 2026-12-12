class Expense {
  final int? id; // null tant que la dépense n'est pas enregistrée en base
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
  /// Objet Dart -> ligne SQLite
  //Map<String, dynamic> toMap() => {
    ///    if (id != null) 'id': id,
       // 'description': description,
        //'amount_mad': amountMad,
        //'date': date.toIso8601String(),
        //'category': category,
      //};
  /// Ligne SQLite -> objet Dart
  factory Expense.fromMap(Map<String, dynamic> map) => Expense(
        id: map['id'] as int?,
        description: map['description'] as String,
        amountMad: (map['amount_mad'] as num).toDouble(),
        date: DateTime.parse(map['date'] as String),
        category: map['category'] as String,
      );
  Map<String, Object?> toMap() => {
  if (id != null) 'id': id,
  'description': description,
  'amount_mad': amountMad,
  'date': '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}',
  'category': category,
};
}