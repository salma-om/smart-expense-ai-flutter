import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/expense_provider.dart';
import '../theme/app_theme.dart';
import '../utils/dashboard_helpers.dart';

/// Paramètres : limites par catégorie du mois (créées avec l'Assistant).
/// N'affiche rien s'il n'y a aucune limite pour ce mois.
class CategoryLimitsPanel extends StatelessWidget {
  final String month;

  const CategoryLimitsPanel({super.key, required this.month});

  Future<void> _delete(BuildContext context) async {
    final ExpenseProvider provider = context.read<ExpenseProvider>();
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Supprimer les limites ?'),
        content: Text(
          'Les limites par catégorie de '
          '${DashboardHelpers.monthLabel(month)} seront supprimées. '
          'Le budget mensuel et les dépenses ne changent pas.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Garder'),
          ),
          FilledButton(
            key: const Key('limits-delete-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok ?? false) provider.deleteCategoryBudgets(month);
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, double> limits = context
        .watch<ExpenseProvider>()
        .categoryBudgetsFor(month);
    if (limits.isEmpty) return const SizedBox.shrink();

    return Container(
      key: const Key('category-limits-panel'),
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Limites par catégorie · ${DashboardHelpers.monthLabel(month)}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Créées avec l\'Assistant. Pour les changer, demande une nouvelle '
            'répartition.',
            style: TextStyle(fontSize: 11, color: AppColors.muted),
          ),
          const SizedBox(height: 8),
          for (final MapEntry<String, double> e in limits.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      e.key,
                      style: const TextStyle(fontSize: 12, color: AppColors.ink),
                    ),
                  ),
                  Text(
                    DashboardHelpers.formatMad(e.value),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const Key('limits-delete'),
              onPressed: () => _delete(context),
              icon: const Icon(Icons.delete_outline_rounded, size: 16),
              label: const Text('Supprimer les limites'),
              style: TextButton.styleFrom(foregroundColor: AppColors.red),
            ),
          ),
        ],
      ),
    );
  }
}
