import 'package:flutter_test/flutter_test.dart';

import 'package:smartexpense_dashboard/data/database_helper.dart';
import 'package:smartexpense_dashboard/models/category_budget.dart';
import 'package:smartexpense_dashboard/models/expense.dart';
import 'package:smartexpense_dashboard/providers/expense_provider.dart';

/// Base factice : enregistre les appels, aucune vraie base SQLite.
class _FakeDb extends Fake implements DatabaseHelper {
  final List<(int, int, int, List<CategoryBudget>)> saved =
      <(int, int, int, List<CategoryBudget>)>[];
  final List<(int, int, int)> deleted = <(int, int, int)>[];

  @override
  Future<List<Expense>> expensesOf(int userId) async => <Expense>[
    Expense(
      id: 1,
      description: 'démo',
      amountMad: 50,
      date: DateTime(2026, 12, 3),
      category: 'Transport',
    ),
  ];

  @override
  Future<List<Map<String, dynamic>>> budgetsOf(int userId) async =>
      <Map<String, dynamic>>[
        <String, dynamic>{'year': 2026, 'month': 12, 'amount_mad': 2000.0},
      ];

  @override
  Future<int> nextExpenseId() async => 2;

  @override
  Future<List<Map<String, dynamic>>> categoryBudgetsOf(int userId) async =>
      <Map<String, dynamic>>[
        <String, dynamic>{
          'year': 2026,
          'month': 12,
          'category': 'Transport',
          'limit_mad': 300.0,
        },
      ];

  @override
  Future<void> saveCategoryBudgets(
    int userId,
    int month,
    int year,
    List<CategoryBudget> budgets,
  ) async => saved.add((userId, month, year, budgets));

  @override
  Future<void> deleteCategoryBudgets(int userId, int month, int year) async =>
      deleted.add((userId, month, year));
}

/// Ancienne base (sans la table) : la lecture des limites échoue.
class _OldDb extends _FakeDb {
  @override
  Future<List<Map<String, dynamic>>> categoryBudgetsOf(int userId) =>
      Future<List<Map<String, dynamic>>>.error(StateError('no such table'));
}

void main() {
  const List<CategoryBudget> plan = <CategoryBudget>[
    CategoryBudget(month: '2027-01', category: 'Alimentation', limitMad: 700),
    CategoryBudget(month: '2027-01', category: 'Transport', limitMad: 300),
  ];

  test('chargement à la connexion, effacement à la déconnexion', () async {
    final ExpenseProvider provider = ExpenseProvider(database: _FakeDb());
    await provider.loadForUser(7);
    expect(provider.categoryBudgetsFor('2026-12'), <String, double>{
      'Transport': 300,
    });
    expect(provider.categoryBudgetsFor('2027-01'), isEmpty);

    provider.clear(); // déconnexion
    expect(provider.categoryBudgets, isEmpty);
  });

  test('échec de lecture des limites : dépenses et budgets chargés', () async {
    final ExpenseProvider provider = ExpenseProvider(database: _OldDb());
    await provider.loadForUser(7);
    expect(provider.allExpenses.length, 1);
    expect(provider.budgetFor('2026-12'), 2000);
    expect(provider.categoryBudgets, isEmpty);
  });

  test('enregistrer remplace les limites du mois (utilisateur, mois, année)',
      () async {
    final _FakeDb db = _FakeDb();
    final ExpenseProvider provider = ExpenseProvider(database: db);
    await provider.loadForUser(7);

    await provider.saveCategoryBudgets('2027-01', plan);
    expect(db.saved.single.$1, 7);
    expect(db.saved.single.$2, 1);
    expect(db.saved.single.$3, 2027);
    expect(db.saved.single.$4, plan);
    expect(provider.categoryBudgetsFor('2027-01'), <String, double>{
      'Alimentation': 700,
      'Transport': 300,
    });
    // Les limites des autres mois ne bougent pas.
    expect(provider.categoryBudgetsFor('2026-12'), <String, double>{
      'Transport': 300,
    });

    provider.deleteCategoryBudgets('2027-01');
    expect(provider.categoryBudgetsFor('2027-01'), isEmpty);
    expect(db.deleted.single, (7, 1, 2027));
  });

  test('sans base (tests, démo) : limites gardées en mémoire', () async {
    final ExpenseProvider provider = ExpenseProvider();
    await provider.saveCategoryBudgets('2027-01', plan);
    expect(provider.categoryBudgetsFor('2027-01').length, 2);
    await provider.saveCategoryBudgets('2027-01', const <CategoryBudget>[]);
    expect(provider.categoryBudgetsFor('2027-01'), isEmpty);
  });

  test('les vues des limites ne sont pas modifiables', () async {
    final ExpenseProvider provider = ExpenseProvider();
    await provider.saveCategoryBudgets('2027-01', plan);
    expect(
      () => provider.categoryBudgetsFor('2027-01')['Santé'] = 1,
      throwsUnsupportedError,
    );
  });
}
