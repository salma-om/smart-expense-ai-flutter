import 'package:flutter/material.dart';

import '../../models/category_total.dart';
import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';
import '../dashboard/category_item.dart';
import '../dashboard/panel.dart';
import 'stats_empty_state.dart';


class CategoryTotalsCard extends StatelessWidget {
  final List<CategoryTotal> categories;
  final double total;
  final ValueChanged<String>? onCategoryTap; 

  const CategoryTotalsCard({
    super.key,
    required this.categories,
    required this.total,
    this.onCategoryTap,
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
              child: CategoryRow(data: category),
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
