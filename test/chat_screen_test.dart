import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smartexpense_dashboard/data/chatbot_rules.dart';
import 'package:smartexpense_dashboard/models/expense.dart';
import 'package:smartexpense_dashboard/providers/expense_provider.dart';
import 'package:smartexpense_dashboard/screens/chat_screen.dart';
import 'package:smartexpense_dashboard/screens/main_shell.dart';
import 'package:smartexpense_dashboard/screens/statistics_screen.dart';
import 'package:smartexpense_dashboard/theme/app_theme.dart';
import 'package:smartexpense_dashboard/utils/dashboard_helpers.dart';

/// Onglet Assistant (chatbot local). Données de démonstration uniquement.
void main() {
  final DateTime now = DateTime.now();
  final DateTime thisMonth = DateTime(now.year, now.month, 1);

  Expense e(double amount, String category) => Expense(
    description: 'démo',
    amountMad: amount,
    date: thisMonth,
    category: category,
  );

  void useTallSurface(WidgetTester tester) {
    tester.view.physicalSize = const Size(1290, 4560);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget wrap(ExpenseProvider provider, Widget home) {
    return ChangeNotifierProvider<ExpenseProvider>.value(
      value: provider,
      child: MaterialApp(theme: AppTheme.light(), home: home),
    );
  }

  Future<void> ask(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('chat-input')), text);
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pumpAndSettle();
  }

  IconButton sendButton(WidgetTester tester) =>
      tester.widget<IconButton>(find.byKey(const Key('chat-send')));

  testWidgets('l\'onglet Assistant est dans la navigation', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    await tester.pumpWidget(wrap(ExpenseProvider(), const MainShell()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('tab-Assistant')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chat-local-banner')), findsOneWidget);
    expect(find.textContaining('simulation locale'), findsWidgets);

    // Les autres onglets restent accessibles.
    await tester.tap(find.byKey(const ValueKey<String>('tab-Paramètres')));
    await tester.pumpAndSettle();
    expect(find.text('Budget mensuel'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('tab-Stats')));
    await tester.pumpAndSettle();
    expect(find.text('Statistiques'), findsOneWidget);
  });

  testWidgets('barre à 6 éléments et chat sur un écran de 360 px', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2220); // 360 x 740 dp
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrap(ExpenseProvider(), const MainShell()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('tab-Assistant')));
    await tester.pumpAndSettle();
    await ask(tester, 'Aide');
    await ask(tester, 'J\'ai un budget de 12345,67 MAD');
    await tester.drag(find.byKey(const Key('chat-list')), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull); // aucun débordement
  });

  testWidgets('envoyer : deux bulles, étiquette simulation locale', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider provider = ExpenseProvider()
      ..add(e(120, 'Transport'));
    await tester.pumpWidget(wrap(provider, const ChatScreen()));

    // Champ vide : bouton désactivé, rien n'est envoyé.
    expect(sendButton(tester).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('chat-input')), '   ');
    await tester.pump();
    expect(sendButton(tester).onPressed, isNull);

    await ask(tester, 'Combien en transport ce mois ?');
    expect(find.text('Combien en transport ce mois ?'), findsOneWidget);
    expect(find.textContaining('120,00 MAD en Transport'), findsOneWidget);
    // Accueil + réponse : deux bulles de l'assistant étiquetées.
    expect(find.textContaining('simulation locale'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('message inconnu : exemples cliquables qui s\'envoient', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    await tester.pumpWidget(wrap(ExpenseProvider(), const ChatScreen()));

    await ask(tester, 'Quel temps fait-il ?');
    expect(find.textContaining('Je n\'ai pas compris'), findsOneWidget);

    await tester.tap(
      find.byKey(ValueKey<String>('suggestion-${kChatExamples[1]}')),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Aucun budget'), findsOneWidget);
  });

  testWidgets('[obligatoire] même total dans Statistiques et le chatbot', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider provider = ExpenseProvider()
      ..add(e(120.5, 'Transport'))
      ..add(e(79.5, 'Transport'))
      ..add(e(300.1, 'Alimentation'));

    await tester.pumpWidget(wrap(provider, const StatisticsScreen()));
    final String statsTotal = tester
        .widget<Text>(find.byKey(const Key('stats-total')))
        .data!;
    expect(statsTotal, '500,10 MAD');
    final Finder transportRow = find.byKey(
      const ValueKey<String>('category-Transport'),
    );
    expect(
      find.descendant(
        of: transportRow,
        matching: find.textContaining('200,00 MAD', findRichText: true),
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(wrap(provider, const ChatScreen()));
    await ask(tester, 'Combien j\'ai dépensé au total ce mois ?');
    expect(find.textContaining('tu as dépensé $statsTotal'), findsOneWidget);
    await ask(tester, 'Combien en transports ?');
    expect(find.textContaining('200,00 MAD en Transport'), findsOneWidget);
  });

  group('carte de planification', () {
    FilledButton confirmButton(WidgetTester tester) =>
        tester.widget<FilledButton>(find.byKey(const Key('plan-confirm')));
    String monthKey() => ExpenseProvider.monthKeyOf(DateTime.now());

    testWidgets('Valider désactivé à 95 %, puis enregistre les limites', (
      WidgetTester tester,
    ) async {
      useTallSurface(tester);
      final ExpenseProvider provider = ExpenseProvider();
      await tester.pumpWidget(wrap(provider, const ChatScreen()));

      await ask(tester, 'J\'ai un budget de 2000 MAD');
      expect(find.byKey(const Key('plan-card')), findsOneWidget);
      expect(find.textContaining('résultat illustratif'), findsOneWidget);
      expect(find.text('Total : 100 %'), findsOneWidget);
      expect(find.textContaining(
        'sera fixé à ${DashboardHelpers.formatMad(2000)}',
      ), findsOneWidget);

      // −5 % sur Alimentation : 95 %, Valider désactivé.
      await tester.tap(find.byKey(const Key('plan-minus-0')));
      await tester.pumpAndSettle();
      expect(find.text('Total : 95 % (il manque 5 %)'), findsOneWidget);
      expect(confirmButton(tester).onPressed, isNull);

      // +5 % sur Transport : retour à 100 %.
      await tester.tap(find.byKey(const Key('plan-plus-1')));
      await tester.pumpAndSettle();
      expect(find.text('Total : 100 %'), findsOneWidget);
      expect(provider.categoryBudgetsFor(monthKey()), isEmpty); // rien encore

      await tester.tap(find.byKey(const Key('plan-confirm')));
      await tester.pumpAndSettle();
      expect(provider.categoryBudgetsFor(monthKey()), <String, double>{
        'Alimentation': 600,
        'Transport': 400,
        'Études': 300,
        'Logement & charges': 300,
        'Loisirs & sorties': 200,
      });
      expect(provider.budgetFor(monthKey()), 2000);
      expect(find.text('Appliquée'), findsOneWidget);
      expect(find.byKey(const Key('plan-confirm')), findsNothing);
      expect(find.textContaining('Répartition appliquée'), findsOneWidget);
    });

    testWidgets('Annuler : aucun réglage modifié', (WidgetTester tester) async {
      useTallSurface(tester);
      final ExpenseProvider provider = ExpenseProvider();
      await provider.setBudget(monthKey(), 1500);
      await tester.pumpWidget(wrap(provider, const ChatScreen()));

      await ask(tester, 'J\'ai un budget de 2000 MAD');
      // Budget existant différent : case proposée, décochée.
      final CheckboxListTile box = tester.widget<CheckboxListTile>(
        find.byKey(const Key('plan-replace-monthly')),
      );
      expect(box.value, isFalse);

      await tester.tap(find.byKey(const Key('plan-cancel')));
      await tester.pumpAndSettle();
      expect(find.text('Annulée'), findsOneWidget);
      expect(provider.categoryBudgetsFor(monthKey()), isEmpty);
      expect(provider.budgetFor(monthKey()), 1500);
    });

    testWidgets('« oui » au clavier = Valider ; budget existant conservé', (
      WidgetTester tester,
    ) async {
      useTallSurface(tester);
      final ExpenseProvider provider = ExpenseProvider();
      await provider.setBudget(monthKey(), 1500);
      await tester.pumpWidget(wrap(provider, const ChatScreen()));

      await ask(tester, 'J\'ai un budget de 2000 MAD');
      await ask(tester, 'oui');
      expect(provider.categoryBudgetsFor(monthKey()).length, 5);
      expect(provider.budgetFor(monthKey()), 1500); // case non cochée
    });

    testWidgets('nouvelle proposition : l\'ancienne carte est remplacée', (
      WidgetTester tester,
    ) async {
      useTallSurface(tester);
      await tester.pumpWidget(wrap(ExpenseProvider(), const ChatScreen()));
      await ask(tester, 'J\'ai un budget de 2000 MAD');
      await ask(tester, 'J\'ai un budget de 3000 MAD');
      expect(find.byKey(const Key('plan-card')), findsNWidgets(2));
      expect(find.text('Remplacée'), findsOneWidget);
      expect(find.byKey(const Key('plan-confirm')), findsOneWidget);
    });
  });
}
