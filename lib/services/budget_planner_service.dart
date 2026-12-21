/// Planification du budget : propose une répartition par catégorie.
///
/// Service PUR (aucun Flutter, aucune base de données) : il calcule une
/// proposition, mais n'enregistre jamais rien. L'enregistrement se fait
/// ailleurs, uniquement après confirmation de l'utilisateur.
/// Résultat illustratif, calculé par simulation locale.
library;

import '../models/category_budget.dart';

/// Part par défaut d'un poste du plan.
class PlanShare {
  final String label;

  /// Catégorie de l'application, ou null pour la réserve.
  final String? category;

  final int percent;

  const PlanShare(this.label, this.category, this.percent);
}

/// Libellé de la réserve (pas une catégorie de dépense).
const String kReserveLabel = 'Épargne & imprévus';

/// Répartition par défaut (somme = 100 %).
const List<PlanShare> kDefaultPlanShares = <PlanShare>[
  PlanShare('Alimentation', 'Alimentation', 35),
  PlanShare('Transport', 'Transport', 15),
  PlanShare('Études', 'Études', 15),
  PlanShare('Logement & charges', 'Logement & charges', 15),
  PlanShare('Loisirs', 'Loisirs & sorties', 10),
  PlanShare(kReserveLabel, null, 10),
];

/// Une ligne du plan.
class PlanLine {
  final String label;
  final String? category;
  final int percent;
  final double amountMad;

  const PlanLine({
    required this.label,
    required this.category,
    required this.percent,
    required this.amountMad,
  });

  bool get isReserve => category == null;
}

/// Proposition de répartition. Immuable : ajuster crée un nouveau plan.
class BudgetPlan {
  /// Mois visé, clé « aaaa-MM ».
  final String month;

  /// Budget à répartir, en MAD.
  final double totalMad;

  final List<PlanLine> lines;

  const BudgetPlan({
    required this.month,
    required this.totalMad,
    required this.lines,
  });

  int get totalPercent => lines.fold<int>(0, (int s, PlanLine l) => s + l.percent);

  /// Seul un plan à exactement 100 % peut être validé.
  bool get isValid => totalPercent == 100;

  /// Somme des montants des lignes.
  double get allocatedMad =>
      lines.fold<int>(0, (int s, PlanLine l) => s + _cents(l.amountMad)) / 100;
}

/// Résultat d'une proposition : un plan OU un message d'erreur clair.
class PlanResult {
  final BudgetPlan? plan;
  final String? error;

  const PlanResult.ok(BudgetPlan this.plan) : error = null;
  const PlanResult.error(String this.error) : plan = null;

  bool get isOk => plan != null;
}

class BudgetPlannerService {
  const BudgetPlannerService({this.shares = kDefaultPlanShares});

  /// Parts par défaut utilisées par [propose].
  final List<PlanShare> shares;

  /// Plafond d'un budget mensuel étudiant.
  static const double maxBudgetMad = 100000;

  /// Pas d'ajustement des boutons −/+ (en points de pourcentage).
  static const int step = 5;

  /// Message d'erreur si le montant n'est pas un budget acceptable.
  String? validateBudget(double? amount) {
    if (amount == null || amount.isNaN || amount.isInfinite) {
      return 'Le budget doit être un nombre, par exemple 2000 MAD.';
    }
    if (_cents(amount) <= 0) {
      return 'Le budget doit être un montant positif, par exemple 2000 MAD.';
    }
    if (amount > maxBudgetMad) {
      return 'Montant trop élevé pour un budget étudiant mensuel '
          '(100 000 MAD maximum).';
    }
    return null;
  }

  /// Propose la répartition par défaut de [budgetMad] pour [month].
  PlanResult propose(double? budgetMad, {required String month}) {
    final String? error = validateBudget(budgetMad);
    if (error != null) return PlanResult.error(error);
    return PlanResult.ok(
      _build(month, budgetMad!, <({String label, String? category, int percent})>[
        for (final PlanShare s in shares)
          (label: s.label, category: s.category, percent: s.percent),
      ]),
    );
  }

  /// Ajoute [delta] points à la ligne [index] (bornée entre 0 et 100).
  /// Le total peut alors ne plus valoir 100 % : le plan devient invalide.
  BudgetPlan adjust(BudgetPlan plan, int index, int delta) {
    return _build(plan.month, plan.totalMad, <({String label, String? category, int percent})>[
      for (int i = 0; i < plan.lines.length; i++)
        (
          label: plan.lines[i].label,
          category: plan.lines[i].category,
          percent: i == index
              ? (plan.lines[i].percent + delta).clamp(0, 100)
              : plan.lines[i].percent,
        ),
    ]);
  }

  /// Limites à enregistrer : sans la réserve ni les lignes à 0 %.
  /// Refuse un plan dont le total ne vaut pas 100 %.
  List<CategoryBudget> toCategoryBudgets(BudgetPlan plan) {
    if (!plan.isValid) {
      throw ArgumentError(
        'La répartition doit totaliser 100 % (actuellement '
        '${plan.totalPercent} %).',
      );
    }
    return <CategoryBudget>[
      for (final PlanLine l in plan.lines)
        if (!l.isReserve && _cents(l.amountMad) > 0)
          CategoryBudget(
            month: plan.month,
            category: l.category!,
            limitMad: l.amountMad,
          ),
    ];
  }

  /// Montants calculés en centimes : chaque ligne est arrondie vers le bas,
  /// puis le reste (quelques centimes) va à la réserve, ou à la plus grosse
  /// ligne si la réserve est à 0 %. La somme vaut donc EXACTEMENT le budget
  /// quand les parts totalisent 100 %.
  BudgetPlan _build(
    String month,
    double totalMad,
    List<({String label, String? category, int percent})> parts,
  ) {
    final int total = _cents(totalMad);
    final List<int> cents = <int>[
      for (final p in parts) total * p.percent ~/ 100,
    ];
    final int percentSum = parts.fold<int>(0, (int s, p) => s + p.percent);
    if (percentSum == 100 && parts.isNotEmpty) {
      final int rest = total - cents.fold<int>(0, (int s, int c) => s + c);
      int target = parts.indexWhere((p) => p.category == null && p.percent > 0);
      if (target < 0) {
        target = 0;
        for (int i = 1; i < parts.length; i++) {
          if (parts[i].percent > parts[target].percent) target = i;
        }
      }
      cents[target] += rest;
    }
    return BudgetPlan(
      month: month,
      totalMad: total / 100,
      lines: List<PlanLine>.unmodifiable(<PlanLine>[
        for (int i = 0; i < parts.length; i++)
          PlanLine(
            label: parts[i].label,
            category: parts[i].category,
            percent: parts[i].percent,
            amountMad: cents[i] / 100,
          ),
      ]),
    );
  }
}

int _cents(double mad) => (mad * 100).round();
