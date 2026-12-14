import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';
import '../dashboard/panel.dart';

/// Total général dépensé sur la période et nombre de dépenses.
class PeriodTotalCard extends StatelessWidget {
  final double total;
  final int count;
  final String monthLabel; // « Décembre 2026 »

  const PeriodTotalCard({
    super.key,
    required this.total,
    required this.count,
    required this.monthLabel,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardPanel(
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Total dépensé · $monthLabel',
                  style: const TextStyle(fontSize: 11, color: AppColors.muted),
                ),
                const SizedBox(height: 4),
                Text(
                  DashboardHelpers.formatMad(total),
                  key: const Key('stats-total'),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          Text(
            count <= 1 ? '$count dépense' : '$count dépenses',
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
