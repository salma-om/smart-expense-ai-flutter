/// Totaux envoyés à l'assistant en ligne (backend RAG + Gemini).
///
/// Tous les chiffres viennent d'expense_calculator.dart (mêmes calculs que
/// l'écran Statistiques). Gemini les RECOPIE : il ne calcule jamais rien.
/// Aucune description de dépense n'est envoyée, seulement des totaux.
/// Les clés suivent le schéma ChatStats de backend/app/models/schemas.py.
library;

import '../models/category_total.dart';
import '../models/expense.dart';
import '../models/stats_models.dart';
import '../utils/dashboard_helpers.dart';
import 'expense_calculator.dart';

Map<String, dynamic> buildChatStats(
  List<Expense> all,
  StatsPeriod period, {
  required double? budget,
  DateTime? now,
}) {
  final DateTime today = now ?? DateTime.now();
  final StatsPeriod previous = period.previous;
  final bool hasBudget = budget != null;
  final BudgetSnapshot snapshot = budgetSnapshot(all, period, budget ?? 0);
  final bool over = hasBudget && snapshot.isOver;

  // Reste par jour : seulement pour le mois en cours et un reste positif.
  double perDay = 0;
  if (hasBudget && StatsPeriod.of(today) == period && snapshot.remaining > 0) {
    final int daysLeft =
        DateTime(today.year, today.month + 1, 0).day - today.day + 1;
    perDay = snapshot.remaining / daysLeft;
  }

  List<Map<String, dynamic>> categories(StatsPeriod p) =>
      <Map<String, dynamic>>[
        for (final CategoryTotal c in monthCategoryTotals(all, p))
          <String, dynamic>{'category': c.category, 'amount': c.amountMad},
      ];

  return <String, dynamic>{
    'month_label': DashboardHelpers.monthLabel(period.key),
    'has_budget': hasBudget,
    'budget': budget ?? 0.0,
    'spent': snapshot.spent,
    'remaining': hasBudget ? snapshot.remaining : 0.0,
    'per_day': perDay,
    'expense_count': expenseCountOf(all, period),
    'percent_used': (snapshot.ratio ?? 0) * 100,
    'is_over': over,
    'overspend': over ? -snapshot.remaining : 0.0,
    'previous_month_label': DashboardHelpers.monthLabel(previous.key),
    'previous_month_spent': monthTotal(all, previous),
    'previous_month_categories': categories(previous),
    'categories': categories(period),
  };
}
