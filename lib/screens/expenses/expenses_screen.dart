import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/expense.dart';
import '../../providers/expense_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';
import '../add_edit/add_edit_expense_screen.dart';

/// Liste des dépenses d'un mois, avec filtre par catégorie.
///
/// * Lecture via [context.watch] : la liste se met à jour dès qu'une dépense
///   est ajoutée, modifiée ou supprimée ailleurs dans l'application.
/// * Ligne touchée -> formulaire en mode modification.
/// * Glissement vers la gauche (ou bouton poubelle) -> suppression confirmée.
class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  /// Mois affiché (« 2026-12 »).
  late String _monthKey;

  /// Filtre courant : « Toutes » ou le nom d'une catégorie.
  String _filter = 'Toutes';

  @override
  void initState() {
    super.initState();
    _monthKey = ExpenseProvider.monthKeyOf(DateTime.now());
  }

  // ---------------------------------------------------------------------------
  // Navigation et sélection du mois
  // ---------------------------------------------------------------------------

  void _previousMonth() {
    setState(() => _monthKey = DashboardHelpers.previousMonthKey(_monthKey));
  }

  void _nextMonth() {
    final String next = DashboardHelpers.nextMonthKey(_monthKey);
    if (next.compareTo(ExpenseProvider.monthKeyOf(DateTime.now())) > 0) return;
    setState(() => _monthKey = next);
  }

  /// Ouvre le formulaire en mode modification pour [expense].
  void _openEdit(Expense expense) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) =>
            AddEditExpenseScreen(expense: expense),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Suppression
  // ---------------------------------------------------------------------------

  /// Boîte de confirmation : renvoie true si l'utilisateur confirme.
  Future<bool> _confirmDelete(Expense expense) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Supprimer cette dépense ?'),
        content: Text(
          '« ${expense.description} » '
          '(${DashboardHelpers.formatMad(expense.amountMad)}) sera supprimée.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            key: const Key('confirm-delete'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  /// Supprime via le provider (action : [context.read]).
  void _delete(Expense expense) {
    context.read<ExpenseProvider>().delete(expense.id);
  }

  @override
  Widget build(BuildContext context) {
    // Écoute : toute mutation du provider reconstruit cette page.
    final ExpenseProvider provider = context.watch<ExpenseProvider>();

    final List<Expense> monthExpenses = provider.inMonth(_monthKey);
    final List<Expense> visible = _filter == 'Toutes'
        ? monthExpenses
        : monthExpenses
            .where((Expense e) => e.category == _filter)
            .toList(growable: false);

    return Scaffold(
      appBar: AppBar(title: const Text('Mes dépenses')),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: <Widget>[
                IconButton(
                  onPressed: _previousMonth,
                  icon: const Icon(Icons.chevron_left_rounded),
                  tooltip: 'Mois précédent',
                ),
                Expanded(
                  child: Text(
                    DashboardHelpers.monthLabel(_monthKey),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: DashboardHelpers.isCurrentMonth(_monthKey)
                      ? null
                      : _nextMonth,
                  icon: const Icon(Icons.chevron_right_rounded),
                  tooltip: 'Mois suivant',
                ),
              ],
            ),
          ),
          if (monthExpenses.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: DropdownButtonFormField<String>(
                key: const Key('filter-category'),
                value: _filter,
                decoration: const InputDecoration(
                  labelText: 'Filtrer par catégorie',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: <DropdownMenuItem<String>>[
                  const DropdownMenuItem<String>(
                    value: 'Toutes',
                    child: Text('Toutes les catégories'),
                  ),
                  for (final String category in DashboardHelpers.categories)
                    DropdownMenuItem<String>(
                      value: category,
                      child: Text(category),
                    ),
                ],
                onChanged: (String? value) {
                  if (value == null) return;
                  setState(() => _filter = value);
                },
              ),
            ),
          Expanded(
            child: visible.isEmpty
                ? const _EmptyExpenses()
                : ListView.separated(
                    padding: const EdgeInsets.only(top: 8, bottom: 24),
                    itemCount: visible.length,
                    separatorBuilder: (BuildContext context, int index) =>
                        const Divider(height: 1, color: AppColors.divider),
                    itemBuilder: (BuildContext context, int index) {
                      final Expense expense = visible[index];
                      return Dismissible(
                        key: ValueKey<String>('expense-${expense.id}'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: AppColors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Icon(
                            Icons.delete_rounded,
                            color: Colors.white,
                          ),
                        ),
                        confirmDismiss: (DismissDirection direction) =>
                            _confirmDelete(expense),
                        onDismissed: (DismissDirection direction) =>
                            _delete(expense),
                        child: ListTile(
                          onTap: () => _openEdit(expense),
                          leading: CircleAvatar(
                            backgroundColor: DashboardHelpers
                                .categoryColor(expense.category)
                                .withAlpha(26),
                            child: Icon(
                              DashboardHelpers.categoryIcon(expense.category),
                              size: 19,
                              color: DashboardHelpers.categoryColor(
                                expense.category,
                              ),
                            ),
                          ),
                          title: Text(expense.description),
                          subtitle: Text(
                            '${expense.category} · '
                            '${DashboardHelpers.shortDate(expense.date)}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                DashboardHelpers.formatMad(expense.amountMad),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                              IconButton(
                                key: ValueKey<String>(
                                  'delete-${expense.id}',
                                ),
                                onPressed: () async {
                                  if (await _confirmDelete(expense)) {
                                    _delete(expense);
                                  }
                                },
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                ),
                                tooltip: 'Supprimer',
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// État vide de la liste des dépenses.
class _EmptyExpenses extends StatelessWidget {
  const _EmptyExpenses();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.receipt_long_rounded, size: 40, color: AppColors.muted),
            SizedBox(height: 12),
            Text(
              'Aucune dépense pour ce mois',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Utilise le bouton « + » pour en ajouter une.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
