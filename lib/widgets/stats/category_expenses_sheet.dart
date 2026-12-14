import 'package:flutter/material.dart';

import '../../models/expense.dart';
import '../../services/stats_calculator.dart';
import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';
import '../expense_tile.dart';

/// Ouvre la liste des dépenses d'une catégorie sur la période.
Future<void> showCategoryExpenses(
  BuildContext context, {
  required String category,
  required String monthLabel,
  required List<Expense> expenses,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (_) => CategoryExpensesSheet(
      category: category,
      monthLabel: monthLabel,
      expenses: expenses,
    ),
  );
}

/// Contenu de la feuille : en-tête (catégorie, mois, total) puis dépenses.
class CategoryExpensesSheet extends StatelessWidget {
  final String category;
  final String monthLabel;
  final List<Expense> expenses; // déjà filtrées et triées

  const CategoryExpensesSheet({
    super.key,
    required this.category,
    required this.monthLabel,
    required this.expenses,
  });

  @override
  Widget build(BuildContext context) {
    final double total = totalOf(expenses);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        category,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        expenses.length <= 1
                            ? '$monthLabel · ${expenses.length} dépense'
                            : '$monthLabel · ${expenses.length} dépenses',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  DashboardHelpers.formatMad(total),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.divider),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: expenses.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: AppColors.divider),
              itemBuilder: (_, int i) => ExpenseTile(expense: expenses[i]),
            ),
          ),
        ],
      ),
    );
  }
}
