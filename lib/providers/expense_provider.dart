import 'package:flutter/foundation.dart';

import '../models/budget_status.dart';
import '../models/category_total.dart';
import '../models/expense.dart';
import '../models/month_summary.dart';

/// Source unique de vérité des dépenses et des budgets mensuels.
///
/// Le tableau de bord est en AFFICHAGE SEUL : il ne fait qu'appeler les
/// getters et les méthodes de calcul ci-dessous. Les autres écrans (formulaire,
/// liste, paramètres) appellent [add], [update], [delete] et [setBudget].
/// Chaque mutation déclenche [notifyListeners], donc le dashboard se rafraîchit
/// tout seul via `context.watch<ExpenseProvider>()`.
///
/// Aucune donnée fictive : le provider démarre vide et se remplit uniquement
/// via la saisie de l'utilisateur (formulaire « Ajouter une dépense »).
class ExpenseProvider extends ChangeNotifier {
  /// Catégorie de repli pour une dépense dont la catégorie est vide ou nulle.
  /// Elle apparaît dans les totaux comme n'importe quelle autre catégorie,
  /// ce qui garantit que la somme des catégories égale le total du mois.
  static const String unclassifiedCategory = 'Non classée';

  /// Normalise le libellé d'une catégorie : espaces retirés, et « Non classée »
  /// si la valeur est vide. La catégorie stockée dans [Expense] n'est jamais
  /// modifiée : cette normalisation ne sert qu'aux regroupements de calcul.
  static String normalizeCategory(String? raw) {
    final String value = (raw ?? '').trim();
    return value.isEmpty ? unclassifiedCategory : value;
  }

  // ---------------------------------------------------------------------------
  // État privé
  // ---------------------------------------------------------------------------

  /// Liste interne des dépenses, jamais exposée en écriture.
  final List<Expense> _expenses = <Expense>[];

  /// Budgets par mois, clé au format « 2026-12 ».
  final Map<String, double> _budgets = <String, double>{};

  // ---------------------------------------------------------------------------
  // Lecture seule
  // ---------------------------------------------------------------------------

  /// Vue non modifiable : les widgets ne peuvent pas altérer la liste.
  List<Expense> get expenses => List<Expense>.unmodifiable(_expenses);

  /// Vue non modifiable des budgets.
  Map<String, double> get budgets => Map<String, double>.unmodifiable(_budgets);

  // ---------------------------------------------------------------------------
  // CRUD — appelé par les écrans « Ajouter / modifier » et « Mes dépenses »
  // ---------------------------------------------------------------------------

  /// Ajoute une dépense et prévient les écouteurs.
  void add(Expense expense) {
    _expenses.add(expense);
    notifyListeners();
  }

  /// Remplace la dépense portant [id]. Sans effet si l'identifiant est inconnu.
  void update(String id, Expense updated) {
    final int index = _expenses.indexWhere((Expense e) => e.id == id);
    if (index == -1) return;
    _expenses[index] = updated;
    notifyListeners();
  }

  /// Supprime la dépense portant [id]. Sans effet si l'identifiant est inconnu.
  void delete(String id) {
    final int before = _expenses.length;
    _expenses.removeWhere((Expense e) => e.id == id);
    if (_expenses.length != before) {
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Budgets mensuels — appelé par l'écran « Paramètres »
  // ---------------------------------------------------------------------------

  /// Définit (ou remplace) le budget du mois [monthKey] (« 2026-12 »).
  void setBudget(String monthKey, double value) {
    _budgets[monthKey] = value < 0 ? 0 : value;
    notifyListeners();
  }

  /// Budget du mois, 0 si aucun budget n'a été défini.
  double budgetFor(String monthKey) => _budgets[monthKey] ?? 0;

  /// Vrai si un budget a explicitement été enregistré pour ce mois.
  bool hasBudget(String monthKey) => _budgets.containsKey(monthKey);

  /// Supprime le budget du mois [monthKey] : le mois repasse à l'état
  /// « aucun budget » (affiché par l'écran Paramètres et le dashboard).
  void deleteBudget(String monthKey) {
    if (_budgets.remove(monthKey) != null) {
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Calculs du tableau de bord — aucun calcul dans les widgets
  // ---------------------------------------------------------------------------

  /// Dépenses du mois [monthKey], de la plus récente à la plus ancienne.
  List<Expense> inMonth(String monthKey) {
    final List<Expense> result = _expenses
        .where((Expense e) => monthKeyOf(e.date) == monthKey)
        .toList()
      ..sort((Expense a, Expense b) => b.date.compareTo(a.date));
    return List<Expense>.unmodifiable(result);
  }

  /// Dernières dépenses du mois ([limit] les plus récentes), déjà triées
  /// de la plus récente à la plus ancienne.
  List<Expense> recentIn(String monthKey, {int limit = 4}) {
    final List<Expense> all = inMonth(monthKey);
    return all.length <= limit ? all : all.sublist(0, limit);
  }

  /// Total dépensé pendant le mois.
  double spentIn(String monthKey) {
    return inMonth(monthKey).fold<double>(
      0,
      (double sum, Expense e) => sum + e.amountMad,
    );
  }

  /// Reste estimé = budget - dépensé. Négatif en cas de dépassement.
  double remaining(String monthKey) {
    return budgetFor(monthKey) - spentIn(monthKey);
  }

  /// Vrai si le total dépensé dépasse le budget du mois.
  /// Un budget à 0 avec des dépenses est donc bien considéré comme dépassé.
  bool isOverBudget(String monthKey) {
    return spentIn(monthKey) > budgetFor(monthKey);
  }

  /// Montant du dépassement, 0 s'il n'y en a pas.
  double overspendAmount(String monthKey) {
    final double over = spentIn(monthKey) - budgetFor(monthKey);
    return over > 0 ? over : 0;
  }

  /// Répartition par catégorie du mois, triée du plus gros au plus petit.
  /// [share] est la part dans le total des dépenses (0 si aucune dépense).
  ///
  /// Règle de cohérence : la somme des lignes retournées est EXACTEMENT
  /// égale à [spentIn] pour ce mois. Une dépense dont la catégorie est vide
  /// est regroupée sous [unclassifiedCategory] (« Non classée ») plutôt
  /// que d'être ignorée silencieusement.
  List<CategoryTotal> byCategory(String monthKey) {
    final Map<String, double> totals = <String, double>{};
    for (final Expense e in inMonth(monthKey)) {
      final String category = normalizeCategory(e.category);
      totals[category] = (totals[category] ?? 0) + e.amountMad;
    }

    final double grandTotal = totals.values.fold<double>(
      0,
      (double sum, double v) => sum + v,
    );

    final List<CategoryTotal> result = totals.entries
        .map((MapEntry<String, double> entry) => CategoryTotal(
              category: entry.key,
              amountMad: entry.value,
              // Protection division par zéro si le mois n'a aucune dépense.
              share: grandTotal == 0 ? 0 : entry.value / grandTotal,
            ))
        .toList()
      ..sort((CategoryTotal a, CategoryTotal b) =>
          b.amountMad.compareTo(a.amountMad));
    return List<CategoryTotal>.unmodifiable(result);
  }

  /// Les [limit] catégories les plus coûteuses du mois.
  List<CategoryTotal> topCategories(String monthKey, {int limit = 3}) {
    final List<CategoryTotal> all = byCategory(monthKey);
    return all.length <= limit ? all : all.sublist(0, limit);
  }

  /// Catégorie dominante du mois, ou null si aucune dépense.
  String? dominantCategory(String monthKey) {
    final List<CategoryTotal> all = byCategory(monthKey);
    return all.isEmpty ? null : all.first.category;
  }

  /// Part du budget consommée, exprimée entre 0 et 1 (peut dépasser 1).
  /// Retourne 0 si le budget vaut 0 : protection contre la division par zéro.
  double percentUsed(String monthKey) {
    final double budget = budgetFor(monthKey);
    if (budget <= 0) return 0;
    return spentIn(monthKey) / budget;
  }

  /// Statut du budget, utilisé pour les couleurs et le bandeau du dashboard.
  /// Les seuils (80 % et 100 %) sont appliqués uniquement ici, jamais dans l'UI.
  BudgetStatus statusFor(String monthKey) {
    if (!hasBudget(monthKey)) return BudgetStatus.noBudget;
    if (isOverBudget(monthKey)) return BudgetStatus.over;
    if (percentUsed(monthKey) >= 0.8) return BudgetStatus.warning;
    return BudgetStatus.safe;
  }

  /// Nombre de jours restants dans le mois (aujourd'hui inclus).
  /// Retourne 0 pour un mois passé ou futur.
  int daysLeftInMonth(String monthKey, {DateTime? now}) {
    final DateTime today = now ?? DateTime.now();
    if (monthKeyOf(today) != monthKey) return 0;
    final int totalDays = DateTime(today.year, today.month + 1, 0).day;
    final int left = totalDays - today.day + 1;
    return left > 0 ? left : 0;
  }

  /// Estimation de dépense possible par jour restant : reste / jours restants.
  /// Retourne 0 si le mois n'est pas en cours, si le reste est négatif ou si
  /// aucun jour ne reste (protection contre la division par zéro).
  double dailyEstimate(String monthKey, {DateTime? now}) {
    final int daysLeft = daysLeftInMonth(monthKey, now: now);
    if (daysLeft <= 0) return 0;
    final double rest = remaining(monthKey);
    if (rest <= 0) return 0;
    return rest / daysLeft;
  }

  /// Résumés des [count] derniers mois (mois courant inclus), du plus ancien
  /// au plus récent. Utilisé par le graphique d'évolution.
  List<MonthSummary> summariesFor(int count, {DateTime? now}) {
    final DateTime today = now ?? DateTime.now();
    final List<MonthSummary> result = <MonthSummary>[];
    for (int i = count - 1; i >= 0; i--) {
      final DateTime d = DateTime(today.year, today.month - i, 1);
      final String key = monthKeyOf(d);
      result.add(MonthSummary(
        monthKey: key,
        spent: spentIn(key),
        budget: budgetFor(key),
        ratio: percentUsed(key),
      ));
    }
    return List<MonthSummary>.unmodifiable(result);
  }

  /// Clé de mois « aaaa-MM » à partir d'une date.
  static String monthKeyOf(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';
}
