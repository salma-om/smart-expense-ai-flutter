import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smartexpense_dashboard/models/expense.dart';
import 'package:smartexpense_dashboard/providers/expense_provider.dart';
import 'package:smartexpense_dashboard/screens/statistics_screen.dart';
import 'package:smartexpense_dashboard/theme/app_theme.dart';
import 'package:smartexpense_dashboard/utils/dashboard_helpers.dart';
import 'package:smartexpense_dashboard/utils/stats_format.dart';
import 'package:smartexpense_dashboard/widgets/dashboard/category_item.dart';
import 'package:smartexpense_dashboard/widgets/expense_tile.dart';
import 'package:smartexpense_dashboard/widgets/stats/category_totals_card.dart';
import 'package:smartexpense_dashboard/widgets/stats/category_expenses_sheet.dart';

/// Tests de l'écran Statistiques (critères d'acceptation de la spec produit).
void main() {
  final DateTime now = DateTime.now();
  final DateTime thisMonth = DateTime(now.year, now.month, 2);
  final DateTime lastMonth = DateTime(now.year, now.month - 1, 2);

  Expense e(double amount, String category, DateTime date) => Expense(
    description: 'démo',
    amountMad: amount,
    date: date,
    category: category,
  );

  void useTallSurface(WidgetTester tester) {
    tester.view.physicalSize = const Size(1290, 4560);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget wrap(ExpenseProvider provider) {
    return ChangeNotifierProvider<ExpenseProvider>.value(
      value: provider,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const StatisticsScreen(),
      ),
    );
  }

  String totalText(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('stats-total'))).data!;

  testWidgets('période vide : message clair, aucun plantage', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    await tester.pumpWidget(wrap(ExpenseProvider()));

    expect(find.byKey(const Key('stats-empty')), findsOneWidget);
    expect(find.text('Aucune dépense sur ces deux mois.'), findsOneWidget);
    expect(totalText(tester), '0,00 MAD');
    expect(tester.takeException(), isNull);
  });

  testWidgets('changer de mois change les totaux', (WidgetTester tester) async {
    useTallSurface(tester);
    final ExpenseProvider provider = ExpenseProvider()
      ..add(e(100, 'Transport', thisMonth))
      ..add(e(40, 'Alimentation', lastMonth));
    await tester.pumpWidget(wrap(provider));

    expect(totalText(tester), '100,00 MAD');

    // Flèche « mois précédent » du sélecteur principal (le premier).
    await tester.tap(find.byKey(const Key('previous-month')).first);
    await tester.pumpAndSettle();
    expect(totalText(tester), '40,00 MAD');
  });

  testWidgets('ajouter une dépense met les statistiques à jour', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider provider = ExpenseProvider();
    await tester.pumpWidget(wrap(provider));
    expect(totalText(tester), '0,00 MAD');

    provider.add(e(1250, 'Logement & charges', thisMonth));
    await tester.pump();

    expect(totalText(tester), DashboardHelpers.formatMad(1250));
    expect(find.byKey(const Key('stats-empty')), findsNothing);
    expect(find.text('Logement & charges'), findsWidgets);
  });

  testWidgets('comparaison : catégorie présente d\'un seul côté', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider provider = ExpenseProvider()
      ..add(e(200, 'Transport', lastMonth))
      ..add(e(260, 'Transport', thisMonth))
      ..add(e(80, 'Santé', thisMonth));
    await tester.pumpWidget(wrap(provider));

    // Global : 200 -> 340, soit +140 MAD et +70 %.
    final Finder total = find.byKey(const Key('comparison-total-delta'));
    expect(
      find.descendant(of: total, matching: find.text('+140,00 MAD')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: total, matching: find.text('+70 %')),
      findsOneWidget,
    );
    // Transport +30 %, Santé absente du mois de référence : « nouveau ».
    expect(find.text('+30 %'), findsOneWidget);
    expect(find.text('nouveau'), findsOneWidget);
  });

  testWidgets('écarts colorés : hausse en rouge, baisse en vert', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider provider = ExpenseProvider()
      ..add(e(100, 'Transport', lastMonth))
      ..add(e(50, 'Loisirs & sorties', lastMonth))
      ..add(e(130, 'Transport', thisMonth));
    await tester.pumpWidget(wrap(provider));

    Color colorOf(String text) =>
        tester.widget<Text>(find.text(text)).style!.color!;
    expect(colorOf('+30,00 MAD'), AppColors.red);
    expect(colorOf('-50,00 MAD'), AppColors.green);
    expect(find.byIcon(Icons.arrow_upward_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_downward_rounded), findsWidgets);
  });

  testWidgets('budget non défini : message et lien vers Paramètres', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    bool opened = false;
    await tester.pumpWidget(
      ChangeNotifierProvider<ExpenseProvider>.value(
        value: ExpenseProvider(),
        child: MaterialApp(
          home: StatisticsScreen(onOpenSettings: () => opened = true),
        ),
      ),
    );

    expect(find.text('Budget non défini'), findsOneWidget);
    await tester.tap(find.text('Paramètres'));
    expect(opened, isTrue);
  });

  testWidgets('budget dépassé : alerte sur la jauge', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider provider = ExpenseProvider()
      ..add(e(120, 'Transport', thisMonth))
      ..setBudget(ExpenseProvider.monthKeyOf(now), 100);
    await tester.pumpWidget(wrap(provider));

    expect(find.byKey(const Key('budget-gauge')), findsOneWidget);
    expect(find.byKey(const Key('budget-over')), findsOneWidget);
    expect(find.textContaining('Budget dépassé de 20,00 MAD'), findsOneWidget);

    provider.setBudget(ExpenseProvider.monthKeyOf(now), 500);
    await tester.pump();
    expect(find.byKey(const Key('budget-over')), findsNothing);
  });

  testWidgets('cartes de synthèse et détail d\'une catégorie', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider provider = ExpenseProvider()
      ..add(
        Expense(
          description: 'Taxi aéroport',
          amountMad: 300,
          date: thisMonth,
          category: 'Transport',
        ),
      )
      ..add(e(20, 'Transport', thisMonth))
      ..add(e(80, 'Alimentation', thisMonth));
    await tester.pumpWidget(wrap(provider));

    final Finder dominant = find.byKey(const Key('highlight-dominant'));
    expect(
      find.descendant(of: dominant, matching: find.text('Transport')),
      findsOneWidget,
    );
    expect(find.text('Taxi aéroport'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('category-Transport')));
    await tester.pumpAndSettle();
    final Finder sheet = find.byType(CategoryExpensesSheet);
    expect(sheet, findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.byType(ExpenseTile)),
      findsNWidgets(2),
    );
    expect(
      find.descendant(of: sheet, matching: find.textContaining('2 dépenses')),
      findsOneWidget,
    );
  });

  testWidgets('graphiques : anneau et évolution d\'une catégorie choisie', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider provider = ExpenseProvider()
      ..add(e(300, 'Transport', thisMonth))
      ..add(e(100, 'Alimentation', thisMonth))
      ..add(e(50, 'Alimentation', lastMonth));
    await tester.pumpWidget(wrap(provider));

    expect(find.byType(PieChart), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);

    // Par défaut : la catégorie dominante du mois.
    DropdownButton<String> dropdown() => tester.widget<DropdownButton<String>>(
      find.byKey(const Key('trend-category')),
    );
    expect(dropdown().value, 'Transport');

    await tester.tap(find.byKey(const Key('trend-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alimentation').last);
    await tester.pumpAndSettle();
    expect(dropdown().value, 'Alimentation');
  });

  testWidgets('sans dépense : pas d\'anneau, message pour l\'évolution', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    await tester.pumpWidget(wrap(ExpenseProvider()));
    expect(find.byType(PieChart), findsNothing);
    expect(find.byType(LineChart), findsNothing);
    expect(
      find.text('Aucune dépense sur les 6 derniers mois.'),
      findsOneWidget,
    );
  });

  testWidgets('observations étiquetées « simulation locale »', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider provider = ExpenseProvider()
      ..add(e(200, 'Transport', lastMonth))
      ..add(e(260, 'Transport', thisMonth));
    await tester.pumpWidget(wrap(provider));

    final Finder label = find.byKey(const Key('simulation-label'));
    expect(label, findsOneWidget);
    expect(
      find.descendant(of: label, matching: find.text('simulation locale')),
      findsOneWidget,
    );
    expect(find.textContaining('Transport a augmenté de 30 %'), findsOneWidget);

    // Même sans observation, l'étiquette reste affichée.
    await tester.pumpWidget(wrap(ExpenseProvider()));
    expect(label, findsOneWidget);
  });

  testWidgets('budget non dépassé : le reste est affiché sur la jauge', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final String key = ExpenseProvider.monthKeyOf(now);
    final ExpenseProvider provider = ExpenseProvider()
      ..add(e(120, 'Transport', thisMonth))
      ..setBudget(key, 500);
    await tester.pumpWidget(wrap(provider));

    final Finder remaining = find.byKey(const Key('budget-remaining'));
    expect(
      tester.widget<Text>(remaining).data,
      'Reste : ${DashboardHelpers.formatMad(380)}',
    );
    expect(find.byKey(const Key('budget-over')), findsNothing);

    // Budget atteint pile : reste 0, pas de dépassement.
    provider.add(e(380, 'Santé', thisMonth));
    await tester.pump();
    expect(
      tester.widget<Text>(remaining).data,
      'Reste : ${DashboardHelpers.formatMad(0)}',
    );

    // Dépassement : le reste disparaît au profit de l'alerte.
    provider.add(e(0.5, 'Santé', thisMonth));
    await tester.pump();
    expect(remaining, findsNothing);
    expect(
      find.text('Budget dépassé de ${DashboardHelpers.formatMad(0.5)}'),
      findsOneWidget,
    );
  });

  testWidgets('validation : somme des catégories affichées = total affiché', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    // Montants choisis pour piéger les arrondis (0,1 + 0,2, centimes).
    final ExpenseProvider provider = ExpenseProvider()
      ..add(e(0.1, 'Alimentation', thisMonth))
      ..add(e(0.2, 'Alimentation', thisMonth))
      ..add(e(10.01, 'Études', thisMonth))
      ..add(e(1250, 'Logement & charges', thisMonth))
      ..add(e(33.33, 'Transport', thisMonth))
      ..add(e(33.33, 'Santé', thisMonth))
      ..add(e(33.34, '', thisMonth))
      ..add(e(19.99, 'Transport', lastMonth))
      ..add(e(0.01, 'Santé', lastMonth));
    await tester.pumpWidget(wrap(provider));

    void expectCoherent() {
      final List<CategoryRow> rows = tester
          .widgetList<CategoryRow>(find.byType(CategoryRow))
          .toList();
      expect(rows, isNotEmpty);
      // Chaque ligne affiche exactement son montant.
      for (final CategoryRow row in rows) {
        expect(
          find.descendant(
            of: find.byWidget(row),
            matching: find.textContaining(
              DashboardHelpers.formatMad(row.data.amountMad),
              findRichText: true,
            ),
          ),
          findsOneWidget,
        );
      }
      final int sumCents = rows.fold<int>(
        0,
        (int s, CategoryRow r) => s + (r.data.amountMad * 100).round(),
      );
      // Total en haut de l'écran et pied « Total » de la liste.
      final String expected = DashboardHelpers.formatMad(sumCents / 100);
      expect(totalText(tester), expected);
      expect(
        find.descendant(
          of: find.byType(CategoryTotalsCard),
          matching: find.text(expected),
        ),
        findsOneWidget,
      );
    }

    expectCoherent(); // mois courant
    await tester.tap(find.byKey(const Key('previous-month')).first);
    await tester.pumpAndSettle();
    expectCoherent(); // mois précédent
  });

  group('libellés des écarts', () {
    test('MAD signé', () {
      expect(deltaMadLabel(40), '+40,00 MAD');
      expect(deltaMadLabel(-100), '-100,00 MAD');
      expect(deltaMadLabel(0), '0,00 MAD');
    });

    test('pourcentage et référence à 0', () {
      expect(deltaPctLabel(13.33, compared: 340), '+13 %');
      expect(deltaPctLabel(-100, compared: 0), '-100 %');
      expect(deltaPctLabel(0.2, compared: 10), '0 %');
      expect(deltaPctLabel(null, compared: 80), 'nouveau');
      expect(deltaPctLabel(null, compared: 0), '—');
    });
  });
}
