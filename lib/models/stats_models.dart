/// Modèles de l'écran Statistiques. Le total par catégorie réutilise
/// `CategoryTotal` (lib/models/category_total.dart).
library;

/// Une période = un mois calendaire : [start] inclus, [endExclusive] exclu.
class StatsPeriod {
  final int year;
  final int month;

  StatsPeriod(this.year, this.month)
    : assert(month >= 1 && month <= 12, 'mois hors de 1..12');

  /// « 2026-12 » -> StatsPeriod(2026, 12).
  factory StatsPeriod.fromKey(String monthKey) {
    final List<String> parts = monthKey.split('-');
    final int year = int.parse(parts[0]);
    final int month = int.parse(parts[1]);
    return StatsPeriod(year, month);
  }

  /// Mois contenant [date].
  factory StatsPeriod.of(DateTime date) => StatsPeriod(date.year, date.month);

  /// Premier jour du mois, 00:00 (inclus).
  DateTime get start => DateTime(year, month);

  /// Premier jour du mois suivant, 00:00 (exclu).
  DateTime get endExclusive => DateTime(year, month + 1);

  /// Clé « aaaa-MM », même format que le reste de l'application.
  String get key => '$year-${month.toString().padLeft(2, '0')}';

  /// Mois précédent (gère le passage d'année).
  StatsPeriod get previous => StatsPeriod.of(DateTime(year, month - 1));

  bool contains(DateTime date) =>
      !date.isBefore(start) && date.isBefore(endExclusive);

  @override
  bool operator ==(Object other) =>
      other is StatsPeriod && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);

  @override
  String toString() => key;
}

/// Écart d'une catégorie entre la période A (référence) et la période B.
class CategoryDelta {
  final String category;
  final double a;
  final double b;

  /// b - a : positif = dépense en hausse.
  final double deltaMad;

  /// Écart en %, null si la référence [a] vaut 0 (afficher « nouveau »).
  final double? deltaPct;

  const CategoryDelta({
    required this.category,
    required this.a,
    required this.b,
    required this.deltaMad,
    required this.deltaPct,
  });
}

/// Comparaison globale et par catégorie de deux périodes.
class PeriodComparison {
  final double totalA;
  final double totalB;
  final double deltaMad;
  final double? deltaPct;
  final List<CategoryDelta> byCategory;

  const PeriodComparison({
    required this.totalA,
    required this.totalB,
    required this.deltaMad,
    required this.deltaPct,
    required this.byCategory,
  });
}

/// Part de l'anneau de répartition.
class DonutSlice {
  final String label;
  final double amountMad;

  /// Part du total, entre 0 et 1.
  final double share;

  /// Vrai pour la part qui regroupe les petites catégories.
  final bool isGroup;

  const DonutSlice({
    required this.label,
    required this.amountMad,
    required this.share,
    this.isGroup = false,
  });
}

/// Total d'une catégorie sur un mois (courbe d'évolution).
class TrendPoint {
  final StatsPeriod period;
  final double totalMad;

  const TrendPoint({required this.period, required this.totalMad});
}
