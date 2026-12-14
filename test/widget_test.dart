import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smartexpense_dashboard/providers/expense_provider.dart';
import 'package:smartexpense_dashboard/screens/add_expense_screen.dart';
import 'package:smartexpense_dashboard/screens/main_shell.dart';
import 'package:smartexpense_dashboard/theme/app_theme.dart';

/// Tests de fumée de l'application fusionnée : le shell démarre sur le
/// tableau de bord, la barre de navigation répond, et le formulaire
/// d'ajout écrit bien dans le provider partagé.
void main() {
  /// Surface assez haute pour que les pages tiennent à l'écran.
  void useTallSurface(WidgetTester tester) {
    tester.view.physicalSize = const Size(1290, 4560);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget appWith(ExpenseProvider provider) {
    return ChangeNotifierProvider<ExpenseProvider>.value(
      value: provider,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const MainShell(),
      ),
    );
  }

  testWidgets('le shell démarre sur le tableau de bord', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    await tester.pumpWidget(appWith(ExpenseProvider()));
    await tester.pumpAndSettle();

    expect(find.text('Tableau de bord'), findsOneWidget);

    // Les 4 onglets + le bouton central sont présents.
    expect(find.text('Accueil'), findsOneWidget);
    expect(find.text('Stats'), findsOneWidget);
    expect(find.byKey(const Key('tab-add')), findsOneWidget);

    // Plus aucun onglet « en préparation » : Statistiques et Paramètres
    // sont branchés.
    expect(
      find.textContaining('en préparation', skipOffstage: false),
      findsNothing,
    );

    // Changer d'onglet ne lève aucune erreur (IndexedStack garde les pages).
    await tester.tap(find.byKey(const ValueKey<String>('tab-Stats')));
    await tester.pumpAndSettle();
    expect(find.text('Statistiques'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('tab-Paramètres')));
    await tester.pumpAndSettle();
    expect(find.text('Budget mensuel'), findsOneWidget);
    expect(find.text('Dictionnaire de catégories'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('tab-Accueil')));
    await tester.pumpAndSettle();

    expect(find.text('Tableau de bord'), findsOneWidget);
  });

  testWidgets('le bouton « Ajouter » enregistre une dépense dans le provider',
      (WidgetTester tester) async {
    useTallSurface(tester);
    final ExpenseProvider provider = ExpenseProvider();
    await tester.pumpWidget(appWith(provider));
    await tester.pumpAndSettle();

    // Ouvre le formulaire.
    await tester.tap(find.byKey(const Key('tab-add')));
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle dépense'), findsOneWidget);

    // Champs de la page formulaire uniquement (le filtre en arrière-plan
    // possède aussi un TextField).
    final Finder form = find.byType(AddExpenseScreen);
    final Finder fields =
        find.descendant(of: form, matching: find.byType(TextField));

    // Description : la catégorie est suggérée automatiquement (« taxi »).
    await tester.enterText(fields.at(0), 'Taxi vers ENIAD');
    await tester.pumpAndSettle();
    expect(find.textContaining('Suggestion automatique'), findsOneWidget);

    // Montant.
    await tester.enterText(fields.at(1), '25,50');
    await tester.pumpAndSettle();

    // Enregistre.
    final Finder save = find.text('Enregistrer la dépense');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    // La dépense vit dans le provider : dashboard et liste la verront.
    expect(provider.expenses.length, 1);
    expect(provider.expenses.single.description, 'Taxi vers ENIAD');
    expect(provider.expenses.single.amountMad, 25.5);
    expect(provider.expenses.single.category, 'Transport');
    expect(provider.expenses.single.id, isNotNull);
  });
}
