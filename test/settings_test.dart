import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartexpense_dashboard/data/categories.dart';
import 'package:smartexpense_dashboard/data/database_helper.dart';
import 'package:smartexpense_dashboard/models/expense.dart';
import 'package:smartexpense_dashboard/providers/expense_provider.dart';
import 'package:smartexpense_dashboard/screens/add_expense_screen.dart';
import 'package:smartexpense_dashboard/screens/main_shell.dart';
import 'package:smartexpense_dashboard/theme/app_theme.dart';
import 'package:smartexpense_dashboard/utils/dashboard_helpers.dart';
import 'package:smartexpense_dashboard/widgets/dashboard/budget_card.dart';

class _PendingWrite extends Fake implements DatabaseHelper {
  final result = Completer<void>();
  final calls = <(int, int, int, double)>[];

  @override
  Future<List<Expense>> expensesOf(int userId) async => [];

  @override
  Future<List<Map<String, dynamic>>> budgetsOf(int userId) async => [
    {'year': 2027, 'month': 1, 'amount_mad': 300.0},
  ];

  @override
  Future<int> nextExpenseId() async => 1;

  @override
  Future<List<String>> userCategoriesOf(int userId) async => [];

  @override
  Future<void> saveBudget(int userId, int month, int year, double amount) {
    calls.add((userId, month, year, amount));
    return result.future;
  }
}

class _PendingRead extends _PendingWrite {
  final budgetRows = Completer<List<Map<String, dynamic>>>();

  @override
  Future<List<Map<String, dynamic>>> budgetsOf(int userId) =>
      userId == 42 ? budgetRows.future : Future.value([]);
}

void main() {
  Future<void> launch(WidgetTester tester, ExpenseProvider provider) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(theme: AppTheme.light(), home: const MainShell()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, Finder button) async {
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  final budget = find.byKey(const Key('budget'));
  final save = find.text('Enregistrer le budget');
  final settingsTab = find.byKey(const Key('tab-Paramètres'));

  test('Le montant respecte les limites et accepte la virgule', () {
    for (final input in ['', '0', '-1', '0,121', '1e6', '10000000.01', 'NaN']) {
      expect(DashboardHelpers.parsePositiveMad(input), isNull);
    }
    expect(DashboardHelpers.parsePositiveMad(' 2050,72 '), 2050.72);
    expect(DashboardHelpers.parsePositiveMad('10000000.00'), 10000000);
  });

  testWidgets(
    'Le mois choisi est commun aux paramètres et au tableau de bord',
    (tester) async {
      final provider = ExpenseProvider()..selectMonth('2026-12');
      await launch(tester, provider);
      await press(tester, find.byKey(const Key('next-month')));
      await press(tester, find.text('Définir un budget'));
      expect(find.text('Janvier 2027'), findsOneWidget);
      expect(provider.budgets, isEmpty);
      await tester.enterText(budget, '0');
      await press(tester, save);
      expect(provider.budgets, isEmpty);
      expect(find.textContaining('Saisis un montant positif'), findsOneWidget);
      await tester.enterText(budget, '1750,50');
      await press(tester, save);
      expect(provider.budgets, {'2027-01': 1750.50});
      await press(tester, find.byKey(const Key('tab-Accueil')));
      final card = tester.widget<BudgetCard>(find.byType(BudgetCard));
      expect(card.budget, 1750.50);
      expect(card.monthLabel, DashboardHelpers.monthLabel('2027-01'));
      await press(tester, settingsTab);
      await press(tester, find.byKey(const Key('month')));
      await press(tester, find.byKey(const Key('month-2')));
      expect(provider.selectedMonth, '2027-02');
      expect(provider.hasBudget('2027-02'), isFalse);
      expect(find.text('1750,50'), findsNothing);
    },
  );

  testWidgets('Une erreur SQLite conserve le budget précédent et la saisie', (
    tester,
  ) async {
    final db = _PendingWrite();
    final provider = ExpenseProvider(database: db);
    await provider.loadForUser(42);
    provider.selectMonth('2027-01');
    await launch(tester, provider);
    await press(tester, settingsTab);
    expect(find.text('300'), findsOneWidget);
    await tester.enterText(budget, '412,25');
    await press(tester, save);
    expect(db.calls, [(42, 1, 2027, 412.25)]);
    expect(provider.budgetFor('2027-01'), 300);
    expect(find.text('Budget mensuel enregistré.'), findsNothing);
    db.result.completeError(StateError('Échec simulé'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Enregistrement impossible'), findsOneWidget);
    expect(find.text('412,25'), findsOneWidget);
    expect(provider.budgetFor('2027-01'), 300);
  });

  test('Une écriture tardive ne passe pas au compte suivant', () async {
    final db = _PendingWrite();
    final provider = ExpenseProvider(database: db);
    await provider.loadForUser(42);
    final pending = provider.setBudget('2027-02', 1234);
    await provider.loadForUser(43);
    db.result.complete();
    await pending;
    expect(provider.hasBudget('2027-02'), isFalse);
    provider.clear();
    await expectLater(provider.setBudget('2027-02', 1), throwsStateError);
    expect(db.calls, [(42, 2, 2027, 1234.0)]);
  });

  test(
    'Une écriture tardive ne modifie pas une nouvelle session du même compte',
    () async {
      final db = _PendingWrite();
      final provider = ExpenseProvider(database: db);
      await provider.loadForUser(42);
      final pending = provider.setBudget('2027-02', 1234);
      await provider.loadForUser(42);
      db.result.complete();
      await pending;
      expect(provider.hasBudget('2027-02'), isFalse);
    },
  );

  test(
    'Un chargement tardif ne remplit pas le budget du compte suivant',
    () async {
      final db = _PendingRead();
      final provider = ExpenseProvider(database: db);
      final pending = provider.loadForUser(42);
      await provider.loadForUser(43);
      db.budgetRows.complete([
        {'year': 2027, 'month': 1, 'amount_mad': 400.0},
      ]);
      await pending;
      expect(provider.budgets, isEmpty);
    },
  );

  testWidgets('Le raccourci du tableau de bord ramène au budget', (
    tester,
  ) async {
    final provider = ExpenseProvider();
    await launch(tester, provider);
    await press(tester, settingsTab);
    await tester.ensureVisible(
      find.textContaining('Les budgets sont enregistrés'),
    );
    await tester.pumpAndSettle();
    expect(budget.hitTestable(), findsNothing);
    await press(tester, find.byKey(const Key('tab-Accueil')));
    await press(tester, find.text('Définir un budget'));
    expect(budget.hitTestable(), findsOneWidget);
  });

  test(
    'Les règles restent propres à la session et aux catégories du projet',
    () {
      final provider = ExpenseProvider();
      final settings = provider.settings;
      expect(settings.rules.length, 18);
      expect(
        settings.rules.every((r) => kCategories.contains(r.category)),
        isTrue,
      );
      expect(settings.validateRule(' CAFE '), isNotNull);
      expect(settings.suggestCategory('business'), isNull);
      expect(settings.suggestCategory('stylo'), 'Études');
      settings.saveRule('bus vers ENIAD', 'Études');
      expect(settings.suggestCategory('Bus vers ENIAD'), 'Études');
      settings.saveRule('navette', 'Transport', index: 0);
      expect(settings.suggestCategory('taxi'), isNull);
      settings.deleteRule(1);
      expect(settings.suggestCategory('bus'), isNull);
      provider.clear();
      expect(provider.settings.suggestCategory('navette'), isNull);
      expect(provider.settings.suggestCategory('bus'), 'Transport');
      expect(provider.settings.suggestCategory('taxi'), 'Transport');
    },
  );

  testWidgets('Les règles personnalisées alimentent le formulaire commun', (
    tester,
  ) async {
    final provider = ExpenseProvider();
    await launch(tester, provider);
    await press(tester, settingsTab);
    await tester.enterText(find.byKey(const Key('keyword')), 'Navette');
    await press(tester, find.text('Ajouter la règle'));
    expect(find.text('19 règles'), findsOneWidget);
    await press(tester, find.byKey(const Key('tab-add')));
    final fields = find.descendant(
      of: find.byType(AddExpenseScreen),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.first, 'Navette vers ENIAD');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Suggestion automatique : Études'),
      findsOneWidget,
    );
    await tester.enterText(fields.last, 'NaN');
    await press(tester, find.text('Enregistrer la dépense'));
    expect(provider.allExpenses, isEmpty);
    expect(find.textContaining('Saisis un montant positif'), findsOneWidget);
    await tester.enterText(fields.last, '10');
    await press(tester, find.text('Enregistrer la dépense'));
    expect(provider.allExpenses.single.category, 'Études');
    provider.settings.deleteRule(18);
    expect(provider.allExpenses.single.category, 'Études');
  });

  testWidgets('Modifier une règle puis annuler ou confirmer sa suppression', (
    tester,
  ) async {
    final provider = ExpenseProvider();
    await launch(tester, provider);
    await press(tester, settingsTab);
    await press(tester, find.byTooltip('Modifier la règle taxi'));
    await tester.enterText(find.byKey(const Key('edit-keyword')), 'BUS');
    await press(tester, find.text('Enregistrer'));
    expect(find.textContaining('Ce mot-clé existe déjà'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('edit-keyword')),
      'Petit train',
    );
    await press(tester, find.byKey(const Key('edit-category')));
    await press(tester, find.text('Santé').last);
    await press(tester, find.text('Enregistrer'));
    expect(provider.settings.suggestCategory('Petit train'), 'Santé');
    expect(provider.settings.suggestCategory('Taxi'), isNull);

    final removeRule = find.byTooltip('Supprimer la règle Petit train');
    await press(tester, removeRule);
    await press(tester, find.text('Annuler'));
    expect(provider.settings.suggestCategory('Petit train'), 'Santé');
    await press(tester, removeRule);
    await press(tester, find.text('Supprimer'));
    expect(provider.settings.rules, hasLength(17));
    expect(provider.settings.suggestCategory('Petit train'), 'Transport');
  });

  testWidgets('Corriger la description conserve la catégorie enregistrée', (
    tester,
  ) async {
    final provider = ExpenseProvider();
    provider.add(
      Expense(
        description: 'Taxi Ecole',
        amountMad: 15,
        date: DateTime.now(),
        category: 'Études',
      ),
    );
    await launch(tester, provider);
    await press(tester, find.text('Taxi Ecole'));
    final form = find.byType(AddExpenseScreen);
    expect(form, findsOneWidget);
    final description = find
        .descendant(of: form, matching: find.byType(TextField))
        .first;
    await tester.enterText(description, 'Taxi vers ENIAD');
    final saveChanges = find.text('Enregistrer les modifications');
    await tester.scrollUntilVisible(
      saveChanges,
      160,
      scrollable: find
          .descendant(of: form, matching: find.byType(Scrollable))
          .first,
    );
    await press(tester, saveChanges);
    expect(provider.allExpenses.single.description, 'Taxi vers ENIAD');
    expect(provider.allExpenses.single.category, 'Études');
  });
}
