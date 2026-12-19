import 'package:flutter_test/flutter_test.dart';

import 'package:smartexpense_dashboard/data/chatbot_rules.dart';
import 'package:smartexpense_dashboard/data/expense_settings.dart';
import 'package:smartexpense_dashboard/models/category_budget.dart';
import 'package:smartexpense_dashboard/models/expense.dart';
import 'package:smartexpense_dashboard/models/stats_models.dart';
import 'package:smartexpense_dashboard/services/budget_planner_service.dart';
import 'package:smartexpense_dashboard/services/chatbot_service.dart';
import 'package:smartexpense_dashboard/services/stats_calculator.dart';
import 'package:smartexpense_dashboard/utils/dashboard_helpers.dart';

/// Chatbot local, fonction A (questions sur les dépenses).
/// Données de démonstration uniquement.
void main() {
  final DateTime now = DateTime(2026, 12, 19);
  final ChatbotService bot = ChatbotService();

  Expense e(double amount, String category, DateTime date) => Expense(
    description: 'démo',
    amountMad: amount,
    date: date,
    category: category,
  );

  final List<Expense> demo = <Expense>[
    e(120.5, 'Transport', DateTime(2026, 12, 2)),
    e(79.5, 'Transport', DateTime(2026, 12, 10)),
    e(300, 'Alimentation', DateTime(2026, 12, 5)),
    e(45, 'Loisirs & sorties', DateTime(2026, 12, 12)),
    e(100, 'Transport', DateTime(2026, 11, 20)),
    e(150, 'Alimentation', DateTime(2026, 11, 3)),
    e(60, 'Études', DateTime(2025, 3, 8)),
  ];

  ChatContext ctx({
    Map<String, double> budgets = const <String, double>{},
    Map<String, Map<String, double>> limits =
        const <String, Map<String, double>>{},
  }) => ChatContext(
    expenses: demo,
    now: now,
    budgets: budgets,
    categoryLimits: limits,
    suggestCategory: ExpenseSettings().suggestCategory,
  );

  ChatIntent intentOf(String message) =>
      bot.analyze(message, now: now).intent;

  group('[obligatoire] message inconnu', () {
    for (final String message in <String>[
      'Quel temps fait-il ?',
      '???',
      '🙂🙂',
      '',
      '   ',
      'azerty qsdfgh',
    ]) {
      test('« $message » -> secours avec 3 exemples, sans erreur', () {
        final ChatReply reply = bot.reply(message, ctx());
        expect(reply.intent, ChatIntent.inconnu);
        expect(reply.text, isNotEmpty);
        expect(reply.suggestions, kChatExamples);
      });
    }
  });

  test('[obligatoire] « transport » et « transports » : même résultat', () {
    final ChatReply one = bot.reply('Combien en transport ce mois ?', ctx());
    final ChatReply many = bot.reply('Combien en transports ce mois ?', ctx());
    expect(many.text, one.text);
    expect(one.text, contains('200,00 MAD'));
    expect(one.text, contains('Transport'));
  });

  group('[obligatoire] total du chatbot = total de Statistiques', () {
    test('par catégorie', () {
      final StatsPeriod dec = StatsPeriod(2026, 12);
      final List<Expense> inDec = filterByPeriod(demo, dec);
      for (final total in totalsByCategory(inDec)) {
        final ChatReply reply = bot.reply(
          'Combien j\'ai dépensé en ${total.category} ce mois ?',
          ctx(),
        );
        expect(
          reply.text,
          contains(DashboardHelpers.formatMad(total.amountMad)),
          reason: total.category,
        );
      }
    });

    test('total général et mois nommé', () {
      final double dec = totalOf(filterByPeriod(demo, StatsPeriod(2026, 12)));
      expect(
        bot.reply('Mes dépenses totales', ctx()).text,
        contains(DashboardHelpers.formatMad(dec)),
      );
      final double nov = totalOf(filterByPeriod(demo, StatsPeriod(2026, 11)));
      expect(
        bot.reply('Total de mes dépenses en novembre', ctx()).text,
        contains(DashboardHelpers.formatMad(nov)),
      );
    });
  });

  group('détection des intentions (exemples du document produit)', () {
    final Map<String, ChatIntent> examples = <String, ChatIntent>{
      'Combien j\'ai dépensé en transport ce mois ?': ChatIntent.totalCategorie,
      'Total alimentation en novembre': ChatIntent.totalCategorie,
      'Mes dépenses du mois dernier': ChatIntent.totalCategorie,
      'Combien il me reste sur mon budget ?': ChatIntent.budgetRestant,
      'Est-ce que j\'ai dépassé mon budget ?': ChatIntent.budgetRestant,
      'Il me reste combien en loisirs ?': ChatIntent.budgetRestant,
      'Où je dépense le plus ?': ChatIntent.categorieDominante,
      'Quelle est ma catégorie principale ?': ChatIntent.categorieDominante,
      'Compare ce mois avec le mois dernier': ChatIntent.comparaison,
      'Mes dépenses ont augmenté ?': ChatIntent.comparaison,
      'Évolution du transport par rapport au mois précédent':
          ChatIntent.comparaison,
      'J\'ai un budget de 2000 MAD': ChatIntent.planifierBudget,
      'Aide-moi à répartir 1500 dh': ChatIntent.planifierBudget,
      'Planifier mon budget de 3000 dirhams': ChatIntent.planifierBudget,
      'J\'ai un budget de 2000 MAD, aide-moi à le répartir':
          ChatIntent.planifierBudget,
      'Aide': ChatIntent.aide,
      'Que peux-tu faire ?': ChatIntent.aide,
      'Bonjour': ChatIntent.aide,
    };
    examples.forEach((String message, ChatIntent expected) {
      test('« $message » -> ${expected.name}', () {
        expect(intentOf(message), expected);
      });
    });
  });

  group('entités', () {
    test('catégories : nom, synonyme, mot-clé du dictionnaire', () {
      List<String> cats(String m) => bot
          .analyze(m, now: now, suggestCategory: ExpenseSettings().suggestCategory)
          .categories;
      expect(cats('combien en logement'), <String>['Logement & charges']);
      expect(cats('combien pour manger'), <String>['Alimentation']);
      expect(cats('combien en taxi'), <String>['Transport']);
      expect(
        cats('transport et alimentation et études et loisirs'),
        <String>['Transport', 'Alimentation', 'Études'],
      );
      expect(cats('combien au total'), isEmpty);
    });

    test('périodes : courant, précédent, mois nommé, passage d\'année', () {
      StatsPeriod p(String m, [DateTime? at]) =>
          bot.analyze(m, now: at ?? now).period;
      expect(p('combien'), StatsPeriod(2026, 12));
      expect(p('combien ce mois'), StatsPeriod(2026, 12));
      expect(p('combien le mois dernier'), StatsPeriod(2026, 11));
      expect(p('combien en novembre'), StatsPeriod(2026, 11));
      expect(p('combien en mars'), StatsPeriod(2026, 3));
      expect(p('combien en mars 2025'), StatsPeriod(2025, 3));
      final DateTime jan = DateTime(2027, 1, 5);
      expect(p('mois précédent', jan), StatsPeriod(2026, 12));
      expect(p('en décembre', jan), StatsPeriod(2026, 12));
    });

    test('montants', () {
      expect(extractAmounts('budget de 2000 MAD'), <double>[2000]);
      expect(extractAmounts('2 000 dh'), <double>[2000]);
      expect(extractAmounts('2000,50 dirhams'), <double>[2000.5]);
      expect(extractAmounts('2000.5'), <double>[2000.5]);
      expect(extractAmounts('2.000 MAD'), <double>[2000]);
      expect(extractAmounts('budget de -500'), <double>[-500]);
      expect(extractAmounts('budget de 0'), <double>[0]);
      expect(extractAmounts('2000 ou 3000'), <double>[2000, 3000]);
      expect(extractAmounts('transport 20 %'), isEmpty);
      expect(extractAmounts('aide-moi'), isEmpty);
      // L'année d'un mois nommé n'est pas un montant.
      expect(bot.analyze('total en mars 2025', now: now).amounts, isEmpty);
    });
  });

  group('réponses', () {
    test('catégorie sans dépense', () {
      expect(
        bot.reply('Combien en santé ce mois ?', ctx()).text,
        'Aucune dépense en Santé en décembre 2026.',
      );
    });

    test('budget restant, dépassé, absent', () {
      final ChatReply ok = bot.reply(
        'Combien il me reste ?',
        ctx(budgets: <String, double>{'2026-12': 1000}),
      );
      expect(ok.text, contains('Il te reste 455,00 MAD'));
      expect(ok.text, contains('13 jours restants'));

      final ChatReply over = bot.reply(
        'Est-ce que j\'ai dépassé mon budget ?',
        ctx(budgets: <String, double>{'2026-12': 500}),
      );
      expect(over.text, contains('dépassé de 45,00 MAD'));

      expect(
        bot.reply('Combien il me reste ?', ctx()).text,
        contains('Aucun budget'),
      );
    });

    test('limites par catégorie dans la réponse budget', () {
      final ChatContext c = ctx(
        budgets: <String, double>{'2026-12': 1000},
        limits: <String, Map<String, double>>{
          '2026-12': <String, double>{'Transport': 150, 'Alimentation': 400},
        },
      );
      expect(
        bot.reply('Il me reste combien en transport ?', c).text,
        contains('dépassée de 50,00 MAD'),
      );
      expect(
        bot.reply('Il me reste combien en alimentation ?', c).text,
        contains('Il te reste 100,00 MAD'),
      );
      expect(
        bot.reply('Combien il me reste ?', c).text,
        contains('Limites dépassées : Transport'),
      );
    });

    test('catégorie dominante', () {
      expect(
        bot.reply('Où je dépense le plus ?', ctx()).text,
        contains('Alimentation : 300,00 MAD'),
      );
    });

    test('comparaison globale, par catégorie, référence vide', () {
      final String global = bot.reply('Compare avec le mois dernier', ctx()).text;
      expect(global, contains('Décembre 2026 : 545,00 MAD'));
      expect(global, contains('Novembre 2026 : 250,00 MAD'));
      expect(global, contains('+295,00 MAD'));
      expect(global, contains('Plus forte hausse : Alimentation'));

      expect(
        bot.reply('Évolution du transport par rapport au mois précédent', ctx())
            .text,
        contains('Transport : 200,00 MAD en décembre 2026 contre 100,00 MAD'),
      );

      expect(
        bot.reply('Compare novembre', ctx()).text,
        contains('Aucune dépense en octobre 2026 (nouveau)'),
      );
    });

    test('aide : 3 exemples cliquables', () {
      expect(bot.reply('Aide', ctx()).suggestions, kChatExamples);
    });
  });

  group('planification (fonction B)', () {
    /// Fausse fonction d'enregistrement : compte les appels.
    late List<(String, List<CategoryBudget>, double?)> writes;
    late ChatbotService planBot;

    setUp(() {
      writes = <(String, List<CategoryBudget>, double?)>[];
      planBot = ChatbotService(
        applyPlan: (String month, List<CategoryBudget> limits, double? m) async =>
            writes.add((month, limits, m)),
      );
    });

    test('proposition : carte 100 %, somme = budget, rien d\'écrit', () {
      final ChatReply r = planBot.reply('J\'ai un budget de 2000 MAD', ctx());
      expect(r.intent, ChatIntent.planifierBudget);
      final BudgetPlan plan = r.plan!;
      expect(plan.totalPercent, 100);
      expect(plan.allocatedMad, 2000);
      expect(plan.month, '2026-12');
      expect(planBot.pendingPlan, same(plan));
      expect(writes, isEmpty);
    });

    group('[obligatoire] budget nul ou négatif refusé', () {
      for (final String m in <String>[
        'J\'ai un budget de 0 MAD',
        'J\'ai un budget de -500 MAD',
      ]) {
        test(m, () {
          final ChatReply r = planBot.reply(m, ctx());
          expect(r.plan, isNull);
          expect(r.text, contains('montant positif'));
          expect(planBot.pendingPlan, isNull);
        });
      }
      test('montant absent, plusieurs montants, trop grand', () {
        expect(planBot.reply('Planifier mon budget', ctx()).text,
            contains('Quel budget'));
        expect(planBot.reply('J\'ai un budget de 2000 ou 3000', ctx()).text,
            contains('un seul montant'));
        expect(planBot.reply('J\'ai un budget de 200000 MAD', ctx()).text,
            contains('100 000 MAD maximum'));
        expect(planBot.pendingPlan, isNull);
      });
    });

    test('[obligatoire] appliquée seulement après confirmation', () async {
      planBot.reply('J\'ai un budget de 2000 MAD', ctx());
      // D'autres questions pendant l'attente : toujours rien d'écrit.
      planBot.reply('Combien en transport ?', ctx());
      planBot.adjustPending(1, 5);
      planBot.adjustPending(5, -5);
      expect(writes, isEmpty);
      expect(planBot.pendingPlan, isNotNull);

      final ChatReply done = await planBot.confirm(ctx());
      expect(writes.length, 1);
      final (String month, List<CategoryBudget> limits, double? monthly) =
          writes.single;
      expect(month, '2026-12');
      expect(limits.map((CategoryBudget b) => b.category), <String>[
        'Alimentation', 'Transport', 'Études', 'Logement & charges',
        'Loisirs & sorties',
      ]);
      expect(limits[1].limitMad, 400); // transport ajusté à 20 %
      expect(monthly, 2000); // pas de budget mensuel : il est fixé
      expect(done.text, contains('Répartition appliquée pour décembre 2026'));
      expect(planBot.pendingPlan, isNull);

      // Une deuxième confirmation n'écrit rien de plus.
      await planBot.confirm(ctx());
      expect(writes.length, 1);
    });

    test('[obligatoire] annuler : rien n\'est appliqué', () async {
      planBot.reply('J\'ai un budget de 2000 MAD', ctx());
      expect(planBot.cancel().text, contains('aucun réglage modifié'));
      await planBot.confirm(ctx());
      expect(writes, isEmpty);
    });

    test('plan à 95 % : confirmation refusée, rien d\'écrit', () async {
      planBot.reply('J\'ai un budget de 2000 MAD', ctx());
      planBot.adjustPending(0, -5);
      final ChatReply r = await planBot.confirm(ctx());
      expect(r.text, contains('100 %'));
      expect(writes, isEmpty);
      expect(planBot.pendingPlan, isNotNull);
    });

    test('budget mensuel existant : remplacé seulement si la case est cochée',
        () async {
      final ChatContext withBudget = ctx(budgets: <String, double>{'2026-12': 1500});
      planBot.reply('J\'ai un budget de 2000 MAD', withBudget);
      await planBot.confirm(withBudget);
      expect(writes.single.$3, isNull);

      planBot.reply('J\'ai un budget de 2000 MAD', withBudget);
      await planBot.confirm(withBudget, replaceMonthlyBudget: true);
      expect(writes.last.$3, 2000);
    });

    test('échec d\'enregistrement : la proposition reste en attente', () async {
      final ChatbotService failing = ChatbotService(
        applyPlan: (_, _, _) async => throw StateError('disque plein'),
      );
      failing.reply('J\'ai un budget de 2000 MAD', ctx());
      final ChatReply r = await failing.confirm(ctx());
      expect(r.text, contains('Enregistrement impossible'));
      expect(failing.pendingPlan, isNotNull);
    });

    test('mots de confirmation', () {
      expect(planBot.confirmationOf('oui'), ConfirmationWord.yes);
      expect(planBot.confirmationOf('Ok, valider !'), ConfirmationWord.yes);
      expect(planBot.confirmationOf('non merci'), ConfirmationWord.no);
      expect(planBot.confirmationOf('Annuler'), ConfirmationWord.no);
      expect(planBot.confirmationOf('oui non'), isNull);
      expect(
        planBot.confirmationOf('oui mais combien en transport ce mois ?'),
        isNull,
      );
      // « oui » sans proposition : rien à confirmer.
      expect(planBot.reply('oui', ctx()).text, contains('rien à confirmer'));
    });

    test('mois de la répartition : mois cité = prochaine occurrence', () {
      String monthOf(String m) => planBot.reply(m, ctx()).plan!.month;
      expect(monthOf('Budget de 2000 MAD pour janvier'), '2027-01');
      expect(monthOf('Budget de 2000 MAD pour décembre'), '2026-12');
      expect(monthOf('Budget de 2000 MAD pour mars 2027'), '2027-03');
    });

    test('nouvelle proposition : remplace l\'ancienne', () {
      planBot.reply('J\'ai un budget de 2000 MAD', ctx());
      planBot.reply('J\'ai un budget de 3000 MAD', ctx());
      expect(planBot.pendingPlan!.totalMad, 3000);
    });
  });
}
