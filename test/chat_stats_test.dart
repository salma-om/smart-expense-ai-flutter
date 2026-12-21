import 'package:flutter_test/flutter_test.dart';

import 'package:smartexpense_dashboard/models/expense.dart';
import 'package:smartexpense_dashboard/models/stats_models.dart';
import 'package:smartexpense_dashboard/providers/expense_provider.dart';
import 'package:smartexpense_dashboard/services/chat_stats.dart';
import 'package:smartexpense_dashboard/services/stats_calculator.dart';

/// Totaux envoyés à Gemini : mêmes chiffres que Statistiques, aucune
/// description de dépense. Données de démonstration uniquement.
void main() {
  final DateTime now = DateTime(2026, 12, 19);
  final StatsPeriod dec = StatsPeriod(2026, 12);

  Expense e(String description, double amount, String category, DateTime d) =>
      Expense(
        description: description,
        amountMad: amount,
        date: d,
        category: category,
      );

  final List<Expense> demo = <Expense>[
    e('Taxi ENIAD secret', 0.1, 'Transport', DateTime(2026, 12, 2)),
    e('Taxi', 0.2, 'Transport', DateTime(2026, 12, 3)),
    e('Courses', 300, 'Alimentation', DateTime(2026, 12, 5)),
    e('Cinéma', 45, 'Loisirs & sorties', DateTime(2026, 11, 12)),
  ];

  test('mêmes chiffres que stats_calculator (écran Statistiques)', () {
    final Map<String, dynamic> s = buildChatStats(
      demo,
      dec,
      budget: 1000,
      now: now,
    );
    final List<Expense> inDec = filterByPeriod(demo, dec);
    expect(s['spent'], totalOf(inDec));
    expect(s['spent'], 300.3); // 0,1 + 0,2 sans erreur d'arrondi
    final List<dynamic> cats = s['categories'] as List<dynamic>;
    final expected = totalsByCategory(inDec);
    expect(cats.length, expected.length);
    for (int i = 0; i < cats.length; i++) {
      expect(cats[i]['category'], expected[i].category);
      expect(cats[i]['amount'], expected[i].amountMad);
    }
    expect(s['remaining'], remainingBudget(totalOf(inDec), 1000));
    expect(s['previous_month_spent'], 45);
    expect(s['month_label'], 'Décembre 2026');
    expect(s['per_day'], closeTo(699.7 / 13, 1e-9));
  });

  test('aucune description de dépense dans les données envoyées', () {
    final String sent = buildChatStats(
      demo,
      dec,
      budget: 1000,
      now: now,
    ).toString();
    expect(sent, isNot(contains('secret')));
    expect(sent, isNot(contains('Taxi')));
  });

  test('sans budget et budget dépassé', () {
    final Map<String, dynamic> none = buildChatStats(
      demo,
      dec,
      budget: null,
      now: now,
    );
    expect(none['has_budget'], isFalse);
    expect(none['remaining'], 0.0);
    final Map<String, dynamic> over = buildChatStats(
      demo,
      dec,
      budget: 200,
      now: now,
    );
    expect(over['is_over'], isTrue);
    expect(over['overspend'], closeTo(100.3, 1e-9));
  });

  test('chatStatsFor du provider : mêmes clés que le schéma du backend', () {
    final ExpenseProvider provider = ExpenseProvider();
    for (final Expense x in demo) {
      provider.add(x);
    }
    final Map<String, dynamic> s = provider.chatStatsFor('2026-12');
    expect(s.keys.toSet(), <String>{
      'month_label',
      'has_budget',
      'budget',
      'spent',
      'remaining',
      'per_day',
      'expense_count',
      'percent_used',
      'is_over',
      'overspend',
      'previous_month_label',
      'previous_month_spent',
      'previous_month_categories',
      'categories',
    });
    expect(s['spent'], 300.3);
    expect(s['expense_count'], 3);
  });
}
