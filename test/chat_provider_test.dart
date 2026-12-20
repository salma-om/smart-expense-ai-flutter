import 'package:flutter_test/flutter_test.dart';

import 'package:smartexpense_dashboard/models/chat_message.dart';
import 'package:smartexpense_dashboard/models/expense.dart';
import 'package:smartexpense_dashboard/providers/chat_provider.dart';
import 'package:smartexpense_dashboard/providers/expense_provider.dart';

import 'chat_test_helpers.dart';

/// Un assistant, deux moteurs : règles locales + Gemini optionnel.
void main() {
  final DateTime now = DateTime(2026, 12, 19);

  ExpenseProvider demo() => ExpenseProvider()
    ..add(
      Expense(
        description: 'Taxi privé',
        amountMad: 120,
        date: DateTime(2026, 12, 2),
        category: 'Transport',
      ),
    )
    ..add(
      Expense(
        description: 'Courses',
        amountMad: 80,
        date: DateTime(2026, 11, 20),
        category: 'Alimentation',
      ),
    );

  ChatProvider make(ExpenseProvider expenses, FakeChatApi api) =>
      ChatProvider(apiService: api, expenses: expenses, clock: () => now);

  test('Gemini désactivé par défaut : rien n\'est envoyé', () async {
    final FakeChatApi api = FakeChatApi();
    final ChatProvider chat = make(demo(), api);
    expect(chat.onlineEnabled, isFalse);
    await chat.sendMessage('Comment économiser sur mes courses ?');
    await chat.sendMessage('Quel temps fait-il ?');
    expect(api.calls, isEmpty);
    expect(chat.messages.last.source, ChatSource.local);
    expect(chat.messages[1].text, contains('assistant en ligne'));
  });

  test(
    'chiffres : toujours le moteur local, même avec Gemini activé',
    () async {
      final FakeChatApi api = FakeChatApi();
      final ChatProvider chat = make(demo(), api)..setOnlineEnabled(true);
      await chat.sendMessage('Combien en transport ce mois ?');
      await chat.sendMessage('J\'ai un budget de 2000 MAD');
      await chat.sendMessage('Combien il me reste ?');
      expect(api.calls, isEmpty);
      expect(chat.messages[1].text, contains('120,00 MAD en Transport'));
    },
  );

  test('conseil avec Gemini activé : réponse IA + totaux calculés', () async {
    final FakeChatApi api = FakeChatApi(answer: 'Cuisine maison.');
    final ChatProvider chat = make(demo(), api)..setOnlineEnabled(true);
    await chat.sendMessage('Comment économiser en novembre ?');

    expect(api.calls.length, 1);
    final Map<String, dynamic> stats = api.calls.single.$2!;
    // Mois compris dans la question, chiffres du service partagé.
    expect(stats['month_label'], 'Novembre 2026');
    expect(stats['spent'], 80);
    expect(stats.toString(), isNot(contains('Taxi privé')));
    expect(chat.messages.last.text, 'Cuisine maison.');
    expect(chat.messages.last.source, ChatSource.gemini);
  });

  test(
    'erreur du backend : repli local, message clair, pas de plantage',
    () async {
      final FakeChatApi api = FakeChatApi(fail: true);
      final ChatProvider chat = make(demo(), api)..setOnlineEnabled(true);
      await chat.sendMessage('Quel temps fait-il ?');
      expect(api.calls.length, 1);
      expect(chat.isLoading, isFalse);
      expect(chat.errorMessage, contains('indisponible'));
      expect(chat.messages.last.source, ChatSource.local);
      expect(chat.messages.last.suggestions, isNotEmpty);
    },
  );

  test('confirmation : rien n\'est écrit avant « Valider »', () async {
    final ExpenseProvider expenses = demo();
    final ChatProvider chat = make(expenses, FakeChatApi());
    await chat.sendMessage('J\'ai un budget de 1000 MAD');
    chat.adjustPlan(1, 5);
    expect(expenses.categoryBudgetsFor('2026-12'), isEmpty);
    await chat.sendMessage('non');
    expect(expenses.categoryBudgetsFor('2026-12'), isEmpty);
    expect(chat.planStatus.values, contains('Annulée'));

    await chat.sendMessage('J\'ai un budget de 1000 MAD');
    await chat.confirmPlan();
    expect(expenses.categoryBudgetsFor('2026-12')['Transport'], 150);
    expect(expenses.budgetFor('2026-12'), 1000);
  });

  test('changement de compte : conversation effacée', () async {
    final ExpenseProvider expenses = demo();
    final ChatProvider chat = make(expenses, FakeChatApi());
    await chat.sendMessage('Combien en transport ?');
    await chat.sendMessage('J\'ai un budget de 1000 MAD');
    expect(chat.messages, isNotEmpty);

    expenses.clear(); // déconnexion
    expect(chat.messages, isEmpty);
    expect(chat.local.pendingPlan, isNull);

    // Une simple modification de données ne vide pas la conversation.
    await chat.sendMessage('Aide');
    expenses.add(
      Expense(
        description: 'x',
        amountMad: 1,
        date: DateTime(2026, 12, 1),
        category: 'Transport',
      ),
    );
    expect(chat.messages, isNotEmpty);
  });
}
