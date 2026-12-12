import 'package:flutter/material.dart';

import '../../models/expense.dart';
import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';
import 'panel.dart';
import 'section_header.dart';

/// Section « Dernières dépenses » : les [expenses] du mois affiché,
/// de la plus récente à la plus ancienne (tri fait par le provider).
/// Un tap sur une ligne ouvre la fiche de modification ([onExpenseTap]).
class RecentExpensesCard extends StatelessWidget {
  final List<Expense> expenses;
  final String monthLabel; // « Décembre 2026 »
  final VoidCallback? onSeeAll; // vers la page Dépenses
  final ValueChanged<Expense>? onExpenseTap; // vers la modification

  const RecentExpensesCard({
    super.key,
    required this.expenses,
    required this.monthLabel,
    this.onSeeAll,
    this.onExpenseTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionHeader(
          title: 'Dernières dépenses',
          trailing: monthLabel,
          action: onSeeAll == null
              ? null
              : TextButton(
                  onPressed: onSeeAll,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: AppColors.blue,
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Tout voir'),
                ),
        ),
        DashboardPanel(
          child: expenses.isEmpty
              ? const _RecentEmptyState()
              : Column(
                  children: <Widget>[
                    for (int i = 0; i < expenses.length; i++) ...<Widget>[
                      if (i > 0)
                        const Divider(height: 1, color: AppColors.divider),
                      _ExpenseRow(
                        data: expenses[i],
                        onTap: onExpenseTap,
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

/// Une dépense : icône de la catégorie, libellé + date, montant.
/// Tap -> ouverture de la fiche de modification (comme « Mes dépenses »).
class _ExpenseRow extends StatelessWidget {
  final Expense data;
  final ValueChanged<Expense>? onTap;

  const _ExpenseRow({required this.data, this.onTap});

  @override
  Widget build(BuildContext context) {
    final Color color = DashboardHelpers.categoryColor(data.category);

    return Semantics(
      button: onTap != null,
      label: onTap == null ? null : 'Modifier la dépense',
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap == null ? null : () => onTap!(data),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: color.withAlpha(26),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  DashboardHelpers.categoryIcon(data.category),
                  size: 15,
                  color: color,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      data.description.isEmpty
                          ? 'Sans description'
                          : data.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DashboardHelpers.shortDate(data.date),
                      style: const TextStyle(fontSize: 10, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                DashboardHelpers.formatMad(data.amountMad),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              if (onTap != null) ...<Widget>[
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 15,
                  color: Color(0xFFA6B2C6),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Message affiché quand le mois n'a aucune dépense.
class _RecentEmptyState extends StatelessWidget {
  const _RecentEmptyState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Text(
        'Aucune dépense récente.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, color: AppColors.muted),
      ),
    );
  }
}
