import 'package:flutter/material.dart';

import '../../models/category_total.dart';
import '../../services/expense_calculator.dart';
import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';
import '../dashboard/category_item.dart';
import '../dashboard/panel.dart';
import 'stats_empty_state.dart';

/// Toutes les catégories de la période (déjà triées), puis le total.
/// La somme des lignes est égale au total affiché.
class CategoryTotalsCard extends StatelessWidget {
  final List<CategoryTotal> categories;
  final double total;
  final ValueChanged<String>? onCategoryTap; // ouvre le détail (B7)

  /// Limites par catégorie du mois (catégorie -> état), vide par défaut.
  final Map<String, CategoryLimitStatus> limits;

  const CategoryTotalsCard({
    super.key,
    required this.categories,
    required this.total,
    this.onCategoryTap,
    this.limits = const <String, CategoryLimitStatus>{},
  });

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) {
      return const DashboardPanel(
        child: StatsEmptyState(
          key: Key('stats-empty'),
          message:
              'Aucune dépense sur ce mois.\n'
              'Ajoutez une dépense pour voir vos statistiques.',
        ),
      );
    }
    return DashboardPanel(
      child: Column(
        children: <Widget>[
          for (final CategoryTotal category in categories)
            InkWell(
              key: ValueKey<String>('category-${category.category}'),
              onTap: onCategoryTap == null
                  ? null
                  : () => onCategoryTap!(category.category),
              borderRadius: BorderRadius.circular(10),
              child: CategoryRow(
                data: category,
                limit: limits[category.category],
              ),
            ),
          const SizedBox(height: 6),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 9),
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Text(
                DashboardHelpers.formatMad(total),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
