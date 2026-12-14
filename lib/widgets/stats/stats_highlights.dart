import 'package:flutter/material.dart';

import '../../models/category_total.dart';
import '../../models/expense.dart';
import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';
import '../dashboard/panel.dart';

/// Deux cartes de synthèse : catégorie dominante et plus grosse dépense.
class StatsHighlights extends StatelessWidget {
  final CategoryTotal dominant;
  final Expense largest;

  const StatsHighlights({
    super.key,
    required this.dominant,
    required this.largest,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _Highlight(
              key: const Key('highlight-dominant'),
              icon: DashboardHelpers.categoryIcon(dominant.category),
              color: DashboardHelpers.categoryColor(dominant.category),
              label: 'Catégorie dominante',
              title: dominant.category,
              detail:
                  '${DashboardHelpers.formatMad(dominant.amountMad)}'
                  ' · ${dominant.percentText}',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _Highlight(
              key: const Key('highlight-largest'),
              icon: Icons.trending_up_rounded,
              color: AppColors.red,
              label: 'Plus grosse dépense',
              title: largest.description,
              detail:
                  '${DashboardHelpers.formatMad(largest.amountMad)}'
                  ' · ${DashboardHelpers.shortDate(largest.date)}',
            ),
          ),
        ],
      ),
    );
  }
}

class _Highlight extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String title;
  final String detail;

  const _Highlight({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    required this.title,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10, color: AppColors.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
