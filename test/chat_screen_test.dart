import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartexpense_dashboard/data/chatbot_rules.dart';
import 'package:smartexpense_dashboard/models/expense.dart';
import 'package:smartexpense_dashboard/providers/chat_provider.dart';
import 'package:smartexpense_dashboard/providers/expense_provider.dart';
import 'package:smartexpense_dashboard/screens/chatbot/chatbot_screen.dart';
import 'package:smartexpense_dashboard/screens/main_shell.dart';
import 'package:smartexpense_dashboard/screens/statistics_screen.dart';
import 'package:smartexpense_dashboard/utils/dashboard_helpers.dart';

import 'chat_test_helpers.dart';

/// Assistant unifié (écran). Données de démonstration uniquement.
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

  ChatProvider chatFor(ExpenseProvider expenses, [FakeChatApi? api]) =>
      ChatProvider(apiService: api ?? FakeChatApi(), expenses: expenses);

  Future<void> ask(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('chat-input')), text);
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pumpAndSettle();
  }

  testWidgets('icône Assistant en haut : ouvre l\'assistant, retour', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider expenses = ExpenseProvider();
    await tester.pumpWidget(
      chatApp(expenses, chatFor(expenses), const MainShell()),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('tab-Assistant')), findsNothing);
    await tester.tap(find.byKey(const Key('assistant-button')));
    await tester.pumpAndSettle();
    expect(find.text('Assistant SmartExpense'), findsOneWidget);
    expect(find.byKey(const Key('chat-privacy-note')), findsOneWidget);
    expect(find.textContaining('désactivé'), findsOneWidget);

    await tester.tap(find.byKey(const Key('chat-back')));
    await tester.pumpAndSettle();
    expect(find.text('Tableau de bord'), findsOneWidget);
  });

  testWidgets('réponse locale : bulles et mention simulation locale', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider expenses = ExpenseProvider()
      ..add(e(120, 'Transport'));
    final FakeChatApi api = FakeChatApi();
    await tester.pumpWidget(
      chatApp(expenses, chatFor(expenses, api), const ChatbotScreen()),
    );

    await ask(tester, '   '); // vide : rien n'est envoyé
    expect(find.text('Assistant SmartExpense'), findsOneWidget);

    await ask(tester, 'Combien en transport ce mois ?');
    expect(find.text('Combien en transport ce mois ?'), findsOneWidget);
    expect(find.textContaining('120,00 MAD en Transport'), findsOneWidget);
    expect(find.text('simulation locale'), findsOneWidget);
    expect(api.calls, isEmpty); // jamais en ligne pour un chiffre
  });

  testWidgets('message inconnu hors ligne : exemples cliquables', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider expenses = ExpenseProvider();
    await tester.pumpWidget(
      chatApp(expenses, chatFor(expenses), const ChatbotScreen()),
    );

    await ask(tester, 'Quel temps fait-il ?');
    expect(find.textContaining('Je n\'ai pas compris'), findsOneWidget);
    await tester.tap(
      find.byKey(ValueKey<String>('suggestion-${kChatExamples[1]}')),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Aucun budget'), findsOneWidget);
  });

  testWidgets('conseil avec Gemini activé : mention IA', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider expenses = ExpenseProvider();
    final FakeChatApi api = FakeChatApi(answer: 'Prépare tes repas.');
    final ChatProvider chat = chatFor(expenses, api)..setOnlineEnabled(true);
    await tester.pumpWidget(chatApp(expenses, chat, const ChatbotScreen()));

    await ask(tester, 'Comment économiser sur mes courses ?');
    expect(find.text('Prépare tes repas.'), findsOneWidget);
    expect(find.text(kGeminiLabel), findsOneWidget);
    expect(api.calls.length, 1);
  });

  testWidgets('[obligatoire] même total dans Statistiques et l\'assistant', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider expenses = ExpenseProvider()
      ..add(e(120.5, 'Transport'))
      ..add(e(79.5, 'Transport'))
      ..add(e(300.1, 'Alimentation'));
    final ChatProvider chat = chatFor(expenses);

    await tester.pumpWidget(chatApp(expenses, chat, const StatisticsScreen()));
    final String statsTotal = tester
        .widget<Text>(find.byKey(const Key('stats-total')))
        .data!;
    expect(statsTotal, '500,10 MAD');
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('category-Transport')),
        matching: find.textContaining('200,00 MAD', findRichText: true),
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(chatApp(expenses, chat, const ChatbotScreen()));
    await ask(tester, 'Combien j\'ai dépensé au total ce mois ?');
    expect(find.textContaining('tu as dépensé $statsTotal'), findsOneWidget);
    await ask(tester, 'Combien en transports ?');
    expect(find.textContaining('200,00 MAD en Transport'), findsOneWidget);
  });

  testWidgets('chat et carte sur un écran de 360 px', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2220); // 360 x 740 dp
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ExpenseProvider expenses = ExpenseProvider();
    await tester.pumpWidget(
      chatApp(expenses, chatFor(expenses), const MainShell()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('assistant-button')));
    await tester.pumpAndSettle();
    await ask(tester, 'Aide');
    await ask(tester, 'J\'ai un budget de 12345,67 MAD');
    await tester.drag(
      find.byKey(const Key('chat-list')),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull); // aucun débordement
  });

  group('carte de planification', () {
    FilledButton confirmButton(WidgetTester tester) =>
        tester.widget<FilledButton>(find.byKey(const Key('plan-confirm')));
    String monthKey() => ExpenseProvider.monthKeyOf(DateTime.now());

    Future<ExpenseProvider> open(WidgetTester tester, {double? budget}) async {
      useTallSurface(tester);
      final ExpenseProvider expenses = ExpenseProvider();
      if (budget != null) await expenses.setBudget(monthKey(), budget);
      await tester.pumpWidget(
        chatApp(expenses, chatFor(expenses), const ChatbotScreen()),
      );
      return expenses;
    }

    testWidgets('Valider désactivé à 95 %, puis enregistre les limites', (
      WidgetTester tester,
    ) async {
      final ExpenseProvider expenses = await open(tester);

      await ask(tester, 'J\'ai un budget de 2000 MAD');
      expect(find.byKey(const Key('plan-card')), findsOneWidget);
      expect(find.textContaining('résultat illustratif'), findsOneWidget);
      expect(find.text('Total : 100 %'), findsOneWidget);
      expect(
        find.textContaining('sera fixé à ${DashboardHelpers.formatMad(2000)}'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('plan-minus-0')));
      await tester.pumpAndSettle();
      expect(find.text('Total : 95 % (il manque 5 %)'), findsOneWidget);
      expect(confirmButton(tester).onPressed, isNull);

      await tester.tap(find.byKey(const Key('plan-plus-1')));
      await tester.pumpAndSettle();
      expect(find.text('Total : 100 %'), findsOneWidget);
      expect(expenses.categoryBudgetsFor(monthKey()), isEmpty);

      await tester.tap(find.byKey(const Key('plan-confirm')));
      await tester.pumpAndSettle();
      expect(expenses.categoryBudgetsFor(monthKey()), <String, double>{
        'Alimentation': 600,
        'Transport': 400,
        'Études': 300,
        'Logement & charges': 300,
        'Loisirs & sorties': 200,
      });
      expect(expenses.budgetFor(monthKey()), 2000);
      expect(find.text('Appliquée'), findsOneWidget);
      expect(find.byKey(const Key('plan-confirm')), findsNothing);
    });

    testWidgets('Annuler : aucun réglage modifié', (WidgetTester tester) async {
      final ExpenseProvider expenses = await open(tester, budget: 1500);
      await ask(tester, 'J\'ai un budget de 2000 MAD');
      final CheckboxListTile box = tester.widget<CheckboxListTile>(
        find.byKey(const Key('plan-replace-monthly')),
      );
      expect(box.value, isFalse);

      await tester.tap(find.byKey(const Key('plan-cancel')));
      await tester.pumpAndSettle();
      expect(find.text('Annulée'), findsOneWidget);
      expect(expenses.categoryBudgetsFor(monthKey()), isEmpty);
      expect(expenses.budgetFor(monthKey()), 1500);
    });

    testWidgets('« oui » au clavier = Valider ; budget existant conservé', (
      WidgetTester tester,
    ) async {
      final ExpenseProvider expenses = await open(tester, budget: 1500);
      await ask(tester, 'J\'ai un budget de 2000 MAD');
      await ask(tester, 'oui');
      expect(expenses.categoryBudgetsFor(monthKey()).length, 5);
      expect(expenses.budgetFor(monthKey()), 1500);
    });

    testWidgets('nouvelle proposition : l\'ancienne carte est remplacée', (
      WidgetTester tester,
    ) async {
      await open(tester);
      await ask(tester, 'J\'ai un budget de 2000 MAD');
      await ask(tester, 'J\'ai un budget de 3000 MAD');
      expect(find.byKey(const Key('plan-card')), findsNWidgets(2));
      expect(find.text('Remplacée'), findsOneWidget);
      expect(find.byKey(const Key('plan-confirm')), findsOneWidget);
    });
  });

  testWidgets('Paramètres : interrupteur Gemini, désactivé par défaut', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider expenses = ExpenseProvider();
    final ChatProvider chat = chatFor(expenses);
    await tester.pumpWidget(chatApp(expenses, chat, const MainShell()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('tab-Paramètres')));
    await tester.pumpAndSettle();

    final Finder toggle = find.byKey(const Key('assistant-online-switch'));
    await tester.ensureVisible(toggle);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(chat.onlineEnabled, isTrue);
  });
}
