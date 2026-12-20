import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../theme/app_theme.dart';
import '../utils/dashboard_helpers.dart';
import '../widgets/expense_tile.dart';
import '../widgets/filter_bar.dart';
import 'add_expense_screen.dart';


class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});

  /// Ouvre le formulaire pré-rempli pour modifier la dépense.
  void _openEditor(BuildContext context, Expense expense) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => AddExpenseScreen(expense: expense),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ExpenseProvider p = context.watch<ExpenseProvider>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
              children: <Widget>[
                // En-tête.
                Text(
                  'Mes dépenses',
                  style: TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1,
                    height: 1.2,
                    color: context.colors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Recherche, filtre et modifie tes dépenses.',
                  style: TextStyle(fontSize: 12, color: context.colors.muted),
                ),
                const SizedBox(height: 18),

                // Recherche + filtres.
                const FilterBar(),
                const SizedBox(height: 17),

                // Nombre de résultats + total affiché.
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      '${p.expenses.length} dépense(s)',
                      style: TextStyle(
                        fontSize: 11,
                        color: context.colors.muted,
                      ),
                    ),
                    Text(
                      DashboardHelpers.formatMad(p.total),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: context.colors.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),

                // Liste des dépenses.
                if (p.expenses.isEmpty)
                  const _EmptyList()
                else
                  _list(context, p),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Carte des lignes : modification au tap, suppression au swipe.
  Widget _list(BuildContext context, ExpenseProvider p) {
    final List<Expense> expenses = p.expenses;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.colors.line),
      ),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < expenses.length; i++) ...<Widget>[
            if (i > 0)
              Divider(height: 1, color: context.colors.divider),
            Dismissible(
              key: ValueKey<int>(expenses[i].id!),
              direction: DismissDirection.endToStart,
              background: Container(
                color: context.colors.red,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 18),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.white,
                ),
              ),
              onDismissed: (DismissDirection _) {
                p.deleteExpense(expenses[i].id!);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('« ${expenses[i].description} » supprimée'),
                  ),
                );
              },
              child: ExpenseTile(
                expense: expenses[i],
                onTap: () => _openEditor(context, expenses[i]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Message affiché quand aucun résultat (état vide de la maquette).
class _EmptyList extends StatelessWidget {
  const _EmptyList();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 27),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.colors.line),
      ),
      child: Column(
        children: <Widget>[
          Icon(
            Icons.receipt_long_rounded,
            size: 30,
            color: context.colors.muted,
          ),
          const SizedBox(height: 8),
          Text(
            'Aucune dépense ici.\nAjoute une dépense ou élargis la période.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, height: 1.7, color: context.colors.muted),
          ),
        ],
      ),
    );
  }
}
