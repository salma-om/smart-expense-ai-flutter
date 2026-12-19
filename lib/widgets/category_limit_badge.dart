import 'package:flutter/material.dart';

import '../services/expense_calculator.dart';
import '../theme/app_theme.dart';
import '../utils/dashboard_helpers.dart';

/// Repère sous une catégorie qui a une limite (planification du budget) :
/// vert sous 80 %, orange de 80 à 100 %, rouge en cas de dépassement.
class CategoryLimitBadge extends StatelessWidget {
  final CategoryLimitStatus status;

  const CategoryLimitBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final Color color = status.isOver
        ? AppColors.red
        : status.isWarning
        ? AppColors.orange
        : AppColors.green;
    final String limit = DashboardHelpers.formatMad(status.limitMad);
    final String text = status.isOver
        ? 'Limite dépassée de '
              '${DashboardHelpers.formatMad(-status.remainingMad)} '
              '(limite $limit)'
        : 'Limite $limit · '
              '${DashboardHelpers.percentLabel(status.ratio ?? 0)} utilisés';

    return Row(
      key: ValueKey<String>('limit-${status.category}'),
      children: <Widget>[
        Icon(
          status.isOver ? Icons.warning_amber_rounded : Icons.flag_rounded,
          size: 12,
          color: color,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: status.isOver ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

/// Bandeau rouge : catégories dont la limite du mois est dépassée.
/// Rien n'est affiché s'il n'y a aucun dépassement.
class CategoryLimitsAlert extends StatelessWidget {
  final List<CategoryLimitStatus> statuses;

  const CategoryLimitsAlert({super.key, required this.statuses});

  @override
  Widget build(BuildContext context) {
    final List<CategoryLimitStatus> over = statuses
        .where((CategoryLimitStatus s) => s.isOver)
        .toList();
    if (over.isEmpty) return const SizedBox.shrink();

    return Container(
      key: const Key('category-limits-alert'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.redSoft,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.redLine),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.warning_amber_rounded,
              color: AppColors.red,
              size: 18,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  over.length == 1
                      ? 'Limite dépassée : ${over.single.category}'
                      : '${over.length} limites dépassées',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.red,
                  ),
                ),
                const SizedBox(height: 2),
                for (final CategoryLimitStatus s in over)
                  Text(
                    '${s.category} : ${DashboardHelpers.formatMad(s.spentMad)} '
                    'pour une limite de ${DashboardHelpers.formatMad(s.limitMad)} '
                    '(+${DashboardHelpers.formatMad(-s.remainingMad)}).',
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.5,
                      color: AppColors.red,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
