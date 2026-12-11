import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smartexpense_dashboard/models/category_total.dart';
import 'package:smartexpense_dashboard/models/expense.dart';
import 'package:smartexpense_dashboard/providers/expense_provider.dart';
import 'package:smartexpense_dashboard/screens/dashboard/dashboard_screen.dart';
import 'package:smartexpense_dashboard/theme/app_theme.dart';
import 'package:smartexpense_dashboard/utils/dashboard_helpers.dart';
import 'package:smartexpense_dashboard/widgets/dashboard/budget_card.dart';
import 'package:smartexpense_dashboard/widgets/dashboard/category_item.dart';
import 'package:smartexpense_dashboard/widgets/dashboard/recent_expenses.dart';

/// Tests du tableau de bord amélioré :
/// * règle de cohérence (somme des catégories == total du mois) ;
/// * catégorie « Non classée » ;
/// * sélecteur mois / année et retour au mois actuel ;
/// * reste estimé négatif et états vides.
void main() {
  String currentMonth() => ExpenseProvider.monthKeyOf(DateTime.now());

  DateTime dayThisMonth(int day) {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month, day);
  }

  /// Agrandit la surface pour que toute la page tienne à l'écran.
  void useTallSurface(WidgetTester tester) {
    tester.view.physicalSize = const Size(1290, 4560);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  /// Dashboard isolé, branché sur le provider comme dans main.dart.
  Widget wrap(ExpenseProvider provider) {
    return ChangeNotifierProvider<ExpenseProvider>.value(
      value: provider,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const DashboardScreen(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Calculs (provider) : cohérence des catégories
  // ---------------------------------------------------------------------------

  group('cohérence des catégories (provider)', () {
    test('une catégorie vide est regroupée sous « Non classée »', () {
      final ExpenseProvider provider = ExpenseProvider();
      provider
        ..add(Expense(
          id: '1',
          description: 'Sandwich sans catégorie',
          amountMad: 40,
          date: DateTime(2026, 12, 2),
          category: '',
        ))
        ..add(Expense(
          id: '2',
          description: 'Bus',
          amountMad: 25,
          date: DateTime(2026, 12, 3),
          category: 'Transport',
        ));

      final List<CategoryTotal> categories = provider.byCategory('2026-12');
      final double sum = categories.fold<double>(
        0,
        (double total, CategoryTotal c) => total + c.amountMad,
      );

      // Règle de cohérence : aucune dépense n'est exclue des totaux.
      expect(sum, closeTo(provider.spentIn('2026-12'), 1e-9));
      expect(sum, 65);

      final CategoryTotal nonClassee = categories.firstWhere(
        (CategoryTotal c) => c.category == ExpenseProvider.unclassifiedCategory,
      );
      expect(nonClassee.amountMad, 40);
      expect(DashboardHelpers.categoryIcon('Non classée'),
          Icons.help_outline_rounded);
    });

    test('une catégorie faite uniquement d\'espaces est normalisée', () {
      final ExpenseProvider provider = ExpenseProvider();
      provider.add(Expense(
        id: '1',
        description: 'Achat divers',
        amountMad: 12,
        date: DateTime(2026, 12, 4),
        category: '   ',
      ));

      expect(provider.byCategory('2026-12').single.category, 'Non classée');
      expect(provider.spentIn('2026-12'), 12);
    });

    test('la catégorie enregistrée reste intacte après recalcul', () {
      final ExpenseProvider provider = ExpenseProvider();
      provider.add(Expense(
        id: '1',
        description: 'Restaurant',
        amountMad: 60,
        date: DateTime(2026, 12, 5),
        category: 'Alimentation',
      ));

      // Tous les recalculs du dashboard sont exécutés.
      provider
        ..byCategory('2026-12')
        ..topCategories('2026-12')
        ..summariesFor(4)
        ..statusFor('2026-12');

      // La catégorie manuelle n'est jamais écrasée par un recalcul.
      expect(provider.expenses.single.category, 'Alimentation');
      expect(provider.byCategory('2026-12').single.category, 'Alimentation');
    });
  });

  // ---------------------------------------------------------------------------
  // Affichage du dashboard
  // ---------------------------------------------------------------------------

  testWidgets('la section catégories affiche « Non classée » et son total', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider provider = ExpenseProvider();
    provider.setBudget(currentMonth(), 1000);
    provider
      ..add(Expense(
        id: '1',
        description: 'Sandwich',
        amountMad: 40,
        date: dayThisMonth(2),
        category: '',
      ))
      ..add(Expense(
        id: '2',
        description: 'Bus',
        amountMad: 60,
        date: dayThisMonth(3),
        category: 'Transport',
      ));

    await tester.pumpWidget(wrap(provider));
    await tester.pumpAndSettle();

    // La catégorie de repli est visible, avec son montant.
    expect(
      find.descendant(
        of: find.byType(TopCategoriesCard),
        matching: find.text('Non classée'),
      ),
      findsOneWidget,
    );

    // Le pied de section affiche le total général du mois (40 + 60).
    expect(
      find.descendant(
        of: find.byType(TopCategoriesCard),
        matching: find.text('Total'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(TopCategoriesCard),
        matching: find.text('100,00 MAD'),
      ),
      findsOneWidget,
    );

    // Et ce total est exactement celui du provider.
    expect(
      DashboardHelpers.formatMad(provider.spentIn(currentMonth())),
      '100,00 MAD',
    );
  });

  testWidgets('le reste estimé peut être négatif', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider provider = ExpenseProvider();
    provider.setBudget(currentMonth(), 100);
    provider.add(Expense(
      id: '1',
      description: 'Ordinateur',
      amountMad: 400,
      date: dayThisMonth(2),
      category: 'Études',
    ));

    await tester.pumpWidget(wrap(provider));
    await tester.pumpAndSettle();

    expect(find.text('Total dépensé'), findsOneWidget);
    expect(find.text('Reste estimé'), findsOneWidget);
    // 100 - 400 = -300 MAD.
    expect(find.text('-300,00'), findsOneWidget);
  });

  testWidgets('le sélecteur change de mois et revient au mois actuel', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final String current = currentMonth();
    final String previous = DashboardHelpers.previousMonthKey(current);

    final ExpenseProvider provider = ExpenseProvider();
    // Budgets distincts : 900 pour ce mois, 500 pour le mois précédent.
    provider
      ..setBudget(current, 900)
      ..setBudget(previous, 500);

    await tester.pumpWidget(wrap(provider));
    await tester.pumpAndSettle();

    // Mois courant : budget de 900 MAD affiché.
    expect(find.textContaining(DashboardHelpers.monthLabel(current)),
        findsWidgets);
    expect(
      find.descendant(
        of: find.byType(BudgetCard),
        matching: find.textContaining('900,00'),
      ),
      findsOneWidget,
    );
    // Pas de bouton « revenir » quand on est déjà sur le mois actuel.
    expect(find.byKey(const Key('current-month')), findsNothing);

    // Mois précédent : tous les indicateurs sont recalculés.
    await tester.tap(find.byKey(const Key('previous-month')));
    await tester.pumpAndSettle();

    expect(find.textContaining(DashboardHelpers.monthLabel(previous)),
        findsWidgets);
    expect(
      find.descendant(
        of: find.byType(BudgetCard),
        matching: find.textContaining('500,00'),
      ),
      findsOneWidget,
    );

    // Retour immédiat au mois actuel.
    await tester.tap(find.byKey(const Key('current-month')));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(BudgetCard),
        matching: find.textContaining('900,00'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('current-month')), findsNothing);
  });

  testWidgets('la boîte de dialogue permet de choisir un mois et une année', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final DateTime now = DateTime.now();
    final ExpenseProvider provider = ExpenseProvider();

    await tester.pumpWidget(wrap(provider));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('month-selector')));
    await tester.pumpAndSettle();

    expect(find.text('Choisir une période'), findsOneWidget);
    expect(find.text('${now.year}'), findsOneWidget);
    expect(find.byKey(ValueKey<String>('month-${now.month}')), findsOneWidget);

    // Annulation : la période affichée ne change pas.
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('Choisir une période'), findsNothing);
    expect(find.textContaining(DashboardHelpers.monthLabel(currentMonth())),
        findsWidgets);
  });

  testWidgets('choisir un mois antérieur depuis la grille', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final DateTime now = DateTime.now();
    // Mois cible : janvier de l'année courante, ou décembre de l'année
    // précédente si nous sommes déjà en janvier.
    final bool goBackAYear = now.month == 1;
    final int targetMonth = goBackAYear ? 12 : 1;
    final String expectedKey = ExpenseProvider.monthKeyOf(
      DateTime(now.year - (goBackAYear ? 1 : 0), targetMonth, 1),
    );

    final ExpenseProvider provider = ExpenseProvider();
    provider.setBudget(expectedKey, 500);

    await tester.pumpWidget(wrap(provider));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('month-selector')));
    await tester.pumpAndSettle();

    if (goBackAYear) {
      await tester.tap(find.byTooltip('Année précédente'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byKey(ValueKey<String>('month-$targetMonth')));
    await tester.pumpAndSettle();

    expect(find.text('Choisir une période'), findsNothing);
    expect(find.textContaining(DashboardHelpers.monthLabel(expectedKey)),
        findsWidgets);
    expect(
      find.descendant(
        of: find.byType(BudgetCard),
        matching: find.textContaining('500,00'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('état vide de la section catégories', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider provider = ExpenseProvider();

    await tester.pumpWidget(wrap(provider));
    await tester.pumpAndSettle();

    expect(find.text('Aucune dépense sur ce mois.'), findsOneWidget);
    expect(find.text('Aucune dépense récente.'), findsOneWidget);
    expect(find.text('Aucun budget défini pour ce mois.'), findsOneWidget);
    expect(find.text('Commence par un budget'), findsOneWidget);
  });

  testWidgets('la section « Dernières dépenses » liste le mois affiché', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider provider = ExpenseProvider();
    provider
      ..add(Expense(
        id: '1',
        description: 'Courses de la semaine',
        amountMad: 120,
        date: dayThisMonth(2),
        category: 'Alimentation',
      ))
      ..add(Expense(
        id: '2',
        description: 'Café',
        amountMad: 25,
        date: dayThisMonth(5),
        category: 'Alimentation',
      ));

    await tester.pumpWidget(wrap(provider));
    await tester.pumpAndSettle();

    final Finder section = find.byType(RecentExpensesCard);
    final Finder cafe = find.descendant(
      of: section,
      matching: find.text('Café'),
    );
    final Finder courses = find.descendant(
      of: section,
      matching: find.text('Courses de la semaine'),
    );

    expect(find.text('Dernières dépenses'), findsOneWidget);
    expect(cafe, findsOneWidget);
    expect(courses, findsOneWidget);

    // La plus récente (jour 5) est affichée au-dessus (tri du provider).
    expect(
      tester.getTopLeft(cafe).dy,
      lessThan(tester.getTopLeft(courses).dy),
    );
  });

  testWidgets('la section « Dernières dépenses » se met à jour tout seule', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider provider = ExpenseProvider();
    provider
      ..add(Expense(
        id: '1',
        description: 'Ordinateur portable',
        amountMad: 400,
        date: dayThisMonth(2),
        category: 'Études',
      ));

    await tester.pumpWidget(wrap(provider));
    await tester.pumpAndSettle();

    final Finder section = find.byType(RecentExpensesCard);
    expect(
      find.descendant(
        of: section,
        matching: find.text('Ordinateur portable'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: section,
        matching: find.text('400,00 MAD'),
      ),
      findsOneWidget,
    );

    // Une dépense ajoutée depuis une autre page apparaît sans action manuelle.
    provider.add(Expense(
      id: '2',
      description: 'Stylo',
      amountMad: 10,
      date: dayThisMonth(6),
      category: 'Études',
    ));
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: section, matching: find.text('Stylo')),
      findsOneWidget,
    );
  });
}
