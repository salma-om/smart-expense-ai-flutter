import 'package:flutter/foundation.dart';

import '../data/categories.dart';
import '../data/database_helper.dart';
import '../data/expense_settings.dart';
import '../models/budget_status.dart';
import '../models/category_budget.dart';
import '../models/category_total.dart';
import '../models/expense.dart';
import '../models/month_summary.dart';
import '../models/stats_models.dart';
import '../services/chat_stats.dart';


class ExpenseProvider extends ChangeNotifier {
  static const String unclassifiedCategory = 'Non classée';
  static String normalizeCategory(String? raw) {
    final String value = (raw ?? '').trim();
    return value.isEmpty ? unclassifiedCategory : value;
  }

  final DatabaseHelper? _db;
  int? _userId;

  ExpenseProvider({DatabaseHelper? database}) : _db = database;

  bool get isSignedIn => _userId != null;

  // Les règles personnalisées appartiennent à la session, sans table dédiée.
  ExpenseSettings _settings = ExpenseSettings();
  ExpenseSettings get settings => _settings;

  // Catégories créées par l'utilisateur (table user_categories).
  final List<String> _customCategories = <String>[];
  List<String> get customCategories => List<String>.unmodifiable(_customCategories);

  /// Les 14 catégories de base suivies des catégories personnalisées.
  List<String> get allCategories =>
      <String>[...kCategories, ..._customCategories];

  /// Ajoute une catégorie (après confirmation de l'utilisateur).
  /// Retourne un message d'erreur, ou null si tout va bien.
  String? addCustomCategory(String raw) {
    final String name = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty || name.length > 40) {
      return 'Le nom doit contenir entre 1 et 40 caractères.';
    }
    final String key = name.toLowerCase();
    if (allCategories.any((String c) => c.toLowerCase() == key)) {
      return 'Cette catégorie existe déjà.';
    }
    _customCategories.add(name);
    notifyListeners();
    _persist((DatabaseHelper db, int userId) => db.insertUserCategory(userId, name));
    return null;
  }

  String _selectedMonth = monthKeyOf(DateTime.now());
  String get selectedMonth => _selectedMonth;

  void selectMonth(String key) {
    if (key == _selectedMonth) return;
    _selectedMonth = key;
    notifyListeners();
  }

  Future<void> loadForUser(int userId) async {
    clear();
    _userId = userId;
    final settings = _settings;
    final DatabaseHelper? db = _db;
    if (db == null) {
      notifyListeners();
      return;
    }
    try {
      final expenses = await db.expensesOf(userId);
      final budgetRows = await db.budgetsOf(userId);
      final nextId = await db.nextExpenseId();
      // Les catégories personnalisées ne doivent jamais bloquer le chargement
      // des dépenses et du budget : en cas d'échec, on continue sans elles.
      List<String> custom = <String>[];
      try {
        custom = await db.userCategoriesOf(userId);
      } catch (error) {
        debugPrint('Catégories personnalisées indisponibles : $error');
      }
      // Les lectures d'une session fermée ne doivent pas remplir la suivante.
      if (!identical(settings, _settings)) return;

      _expenses.addAll(expenses);
      _customCategories.addAll(custom);
      for (final row in budgetRows) {
        final int year = row['year'] as int;
        final int month = row['month'] as int;
        _budgets['$year-${month.toString().padLeft(2, '0')}'] =
            (row['amount_mad'] as num).toDouble();
      }
      // La table des ids est partagée entre utilisateurs.
      _nextId = nextId;
    } catch (error) {
      debugPrint('Chargement SQLite impossible : $error');
    }
    // Limites par catégorie (chatbot) : lecture SÉPARÉE, pour qu'un échec
    // ne bloque jamais le chargement des dépenses et des budgets.
    try {
      final categoryRows = await db.categoryBudgetsOf(userId);
      if (identical(settings, _settings)) {
        for (final row in categoryRows) {
          final CategoryBudget b = CategoryBudget.fromRow(row);
          (_categoryBudgets[b.month] ??= <String, double>{})[b.category] =
              b.limitMad;
        }
      }
    } catch (error) {
      debugPrint('Limites par catégorie non chargées : $error');
    }
    if (identical(settings, _settings)) notifyListeners();
  }

  void clear() {
    _expenses.clear();
    _budgets.clear();
    _categoryBudgets.clear();
    _customCategories.clear();
    _settings = ExpenseSettings();
    _selectedMonth = monthKeyOf(DateTime.now());
    _nextId = 1;
    _userId = null;
    _search = '';
    _category = null;
    _from = null;
    _to = null;
    _newestFirst = true;
    notifyListeners();
  }

  void _persist(Future<void> Function(DatabaseHelper db, int userId) write) {
    final DatabaseHelper? db = _db;
    final int? userId = _userId;
    if (db == null || userId == null) return;
    write(db, userId).catchError((Object error) {
      debugPrint('Écriture SQLite ignorée : $error');
    });
  }

  /// « 2026-12 » -> (année 2026, mois 12).
  static ({int year, int month}) _monthParts(String monthKey) {
    final List<String> parts = monthKey.split('-');
    final int year = int.tryParse(parts[0]) ?? DateTime.now().year;
    final int month = parts.length > 1
        ? (int.tryParse(parts[1]) ?? DateTime.now().month)
        : DateTime.now().month;
    return (year: year, month: month.clamp(1, 12));
  }

  // ---------------------------------------------------------------------------
  // État privé
  // ---------------------------------------------------------------------------

  /// Liste interne des dépenses, jamais exposée en écriture.
  final List<Expense> _expenses = <Expense>[];

  /// Budgets par mois, clé au format « 2026-12 ».
  final Map<String, double> _budgets = <String, double>{};

  /// Limites par catégorie : mois « 2026-12 » -> (catégorie -> limite).
  final Map<String, Map<String, double>> _categoryBudgets =
      <String, Map<String, double>>{};

  /// Compteur d'identifiants : remplace l'AUTOINCREMENT de la base de données.
  int _nextId = 1;

  // Filtres de la page « Mes dépenses » (ils ne touchent jamais aux données).
  String _search = '';
  String? _category; // null = toutes les catégories
  DateTime? _from; // champ « Du »
  DateTime? _to; // champ « Au »
  bool _newestFirst = true;

  // ---------------------------------------------------------------------------
  // Lecture seule
  // ---------------------------------------------------------------------------

  /// Toutes les dépenses, sans filtre ni tri (utilisée par le formulaire).
  List<Expense> get allExpenses => List<Expense>.unmodifiable(_expenses);

  /// Vue non modifiable des budgets.
  Map<String, double> get budgets => Map<String, double>.unmodifiable(_budgets);

  /// Dépenses visibles dans la page « Mes dépenses » : filtres appliqués,
  /// déjà triées selon [newestFirst].
  List<Expense> get expenses {
    final String search = _search.trim().toLowerCase();

    final List<Expense> result = _expenses.where((Expense e) {
      if (search.isNotEmpty &&
          !e.description.toLowerCase().contains(search)) {
        return false;
      }
      if (_category != null && normalizeCategory(e.category) != _category) {
        return false;
      }
      if (_from != null && e.date.isBefore(_startOfDay(_from!))) {
        return false;
      }
      if (_to != null && e.date.isAfter(_endOfDay(_to!))) {
        return false;
      }
      return true;
    }).toList()
      ..sort((Expense a, Expense b) => _newestFirst
          ? b.date.compareTo(a.date)
          : a.date.compareTo(b.date));

    return List<Expense>.unmodifiable(result);
  }

  /// Total des dépenses visibles (filtres compris).
  double get total =>
      expenses.fold<double>(0, (double sum, Expense e) => sum + e.amountMad);

  /// Filtres actuels, lus par la barre de filtres.
  String? get category => _category;
  DateTime? get from => _from;
  DateTime? get to => _to;
  bool get newestFirst => _newestFirst;

  /// Vrai si au moins un filtre est actif (affiche « Effacer les filtres »).
  bool get hasFilters =>
      _search.isNotEmpty || _category != null || _from != null || _to != null;

  static DateTime _startOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day);

  static DateTime _endOfDay(DateTime d) =>
      DateTime(d.year, d.month, d.day, 23, 59, 59);

  // ---------------------------------------------------------------------------
  // Filtres — appelés par la barre de filtres de « Mes dépenses »
  // ---------------------------------------------------------------------------

  void setSearch(String value) {
    _search = value;
    notifyListeners();
  }

  void setCategory(String? value) {
    _category = value;
    notifyListeners();
  }

  void setFrom(DateTime? value) {
    _from = value;
    notifyListeners();
  }

  void setTo(DateTime? value) {
    _to = value;
    notifyListeners();
  }

  void setNewestFirst(bool value) {
    _newestFirst = value;
    notifyListeners();
  }

  void resetFilters() {
    _search = '';
    _category = null;
    _from = null;
    _to = null;
    _newestFirst = true;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // CRUD — appelé par le formulaire et la liste « Mes dépenses »
  // ---------------------------------------------------------------------------

  void add(Expense expense) {
    final int id = expense.id ?? _nextId++;
    final Expense saved = Expense(
      id: id,
      description: expense.description,
      amountMad: expense.amountMad,
      date: expense.date,
      category: expense.category,
    );
    _expenses.add(saved);
    notifyListeners();
    // Persistance avec le user_id de la session (ignorée sans session).
    _persist((DatabaseHelper db, int userId) => db.insertExpense(userId, saved));
  }

  /// Remplace la dépense portant [id]. Sans effet si l'identifiant est inconnu.
  void update(int id, Expense updated) {
    final int index = _expenses.indexWhere((Expense e) => e.id == id);
    if (index == -1) return;
    final Expense saved = Expense(
      id: id,
      description: updated.description,
      amountMad: updated.amountMad,
      date: updated.date,
      category: updated.category,
    );
    _expenses[index] = saved;
    notifyListeners();
    _persist((DatabaseHelper db, int userId) => db.updateExpense(userId, saved));
  }

  /// Supprime la dépense portant [id]. Sans effet si l'identifiant est inconnu.
  void deleteExpense(int id) {
    final int before = _expenses.length;
    _expenses.removeWhere((Expense e) => e.id == id);
    if (_expenses.length != before) {
      notifyListeners();
      _persist((DatabaseHelper db, int userId) => db.deleteExpense(userId, id));
    }
  }

  // ---------------------------------------------------------------------------
  // Budgets mensuels — appelé par l'écran « Paramètres »
  // ---------------------------------------------------------------------------

  /// Un seul budget par (utilisateur, mois, année) : la base le garantit.
  Future<void> setBudget(String monthKey, double value) async {
    final double stored = value < 0 ? 0 : value;
    final DatabaseHelper? db = _db;
    if (db != null) {
      final int? userId = _userId;
      if (userId == null) throw StateError('Session fermée');
      final settings = _settings;
      final parts = _monthParts(monthKey);
      // Attendre la transaction avant d’afficher le nouveau budget.
      await db.saveBudget(userId, parts.month, parts.year, stored);
      if (!identical(settings, _settings)) return;
    }
    _budgets[monthKey] = stored;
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
      final ({int year, int month}) parts = _monthParts(monthKey);
      _persist((DatabaseHelper db, int userId) =>
          db.deleteBudget(userId, parts.month, parts.year));
    }
  }

  // ---------------------------------------------------------------------------
  // Limites par catégorie — écrites par le chatbot APRÈS confirmation
  // ---------------------------------------------------------------------------

  /// Toutes les limites (vue non modifiable) : mois -> (catégorie -> limite).
  Map<String, Map<String, double>> get categoryBudgets =>
      Map<String, Map<String, double>>.unmodifiable(<String, Map<String, double>>{
        for (final MapEntry<String, Map<String, double>> e
            in _categoryBudgets.entries)
          e.key: Map<String, double>.unmodifiable(e.value),
      });

  /// Limites du mois [monthKey] (catégorie -> limite), vide si aucune.
  Map<String, double> categoryBudgetsFor(String monthKey) =>
      Map<String, double>.unmodifiable(
        _categoryBudgets[monthKey] ?? const <String, double>{},
      );

  /// Remplace toutes les limites du mois [monthKey] par [budgets].
  /// Comme setBudget : on attend SQLite avant de mettre l'écran à jour.
  Future<void> saveCategoryBudgets(
    String monthKey,
    List<CategoryBudget> budgets,
  ) async {
    final DatabaseHelper? db = _db;
    if (db != null) {
      final int? userId = _userId;
      if (userId == null) throw StateError('Session fermée');
      final settings = _settings;
      final parts = _monthParts(monthKey);
      await db.saveCategoryBudgets(userId, parts.month, parts.year, budgets);
      if (!identical(settings, _settings)) return;
    }
    if (budgets.isEmpty) {
      _categoryBudgets.remove(monthKey);
    } else {
      _categoryBudgets[monthKey] = <String, double>{
        for (final CategoryBudget b in budgets) b.category: b.limitMad,
      };
    }
    notifyListeners();
  }

  /// Supprime les limites par catégorie du mois [monthKey].
  void deleteCategoryBudgets(String monthKey) {
    if (_categoryBudgets.remove(monthKey) != null) {
      notifyListeners();
      final ({int year, int month}) parts = _monthParts(monthKey);
      _persist((DatabaseHelper db, int userId) =>
          db.deleteCategoryBudgets(userId, parts.month, parts.year));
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

    // Pourcentages entiers affichés : répartis au plus fort reste pour que

    final List<MapEntry<String, double>> entries = totals.entries.toList();
    final List<int> percents = _integerPercents(
      entries.map((MapEntry<String, double> e) => e.value),
      grandTotal,
    );

    final List<CategoryTotal> result = <CategoryTotal>[
      for (int i = 0; i < entries.length; i++)
        CategoryTotal(
          category: entries[i].key,
          amountMad: entries[i].value,
          // Protection division par zéro si le mois n'a aucune dépense.
          share: grandTotal == 0 ? 0 : entries[i].value / grandTotal,
          percent: percents[i],
        ),
    ]..sort((CategoryTotal a, CategoryTotal b) =>
        b.amountMad.compareTo(a.amountMad));
    return List<CategoryTotal>.unmodifiable(result);
  }

  /// Pourcentages entiers dont la somme vaut exactement 100 (si [total] > 0),

  static List<int> _integerPercents(Iterable<double> amounts, double total) {
    final List<double> exact = amounts
        .map((double v) => total == 0 ? 0.0 : v / total * 100)
        .toList();
    final List<int> percents =
        exact.map((double v) => v.floor()).toList();
    if (total == 0) return percents;

    int missing = 100 - percents.fold<int>(0, (int s, int v) => s + v);
    final List<int> order = List<int>.generate(exact.length, (int i) => i)
      ..sort((int a, int b) {
        final double fa = exact[a] - percents[a];
        final double fb = exact[b] - percents[b];
        if (fa != fb) return fb.compareTo(fa); // plus forte décimale d'abord
        return exact[b].compareTo(exact[a]); // puis le plus gros montant
      });

    int index = 0;
    while (missing > 0 && order.isNotEmpty) {
      percents[order[index % order.length]]++;
      missing--;
      index++;
    }
    return percents;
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

  /// Statistiques du mois [monthKey] envoyées à l'assistant.
  /// Aucune description de dépense ne quitte l'appareil.
  /// Les chiffres viennent d'expense_calculator (mêmes calculs que
  /// l'écran Statistiques) : voir services/chat_stats.dart.
  Map<String, dynamic> chatStatsFor(String monthKey) => buildChatStats(
    allExpenses,
    StatsPeriod.fromKey(monthKey),
    budget: hasBudget(monthKey) ? budgetFor(monthKey) : null,
  );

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
