import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';

/// Bandeau rouge affiché seulement quand le budget est dépassé.
class BudgetAlertBanner extends StatelessWidget {
  final double overspend; // montant dépassé, toujours positif
  final double budget; // limite du mois

  const BudgetAlertBanner({
    super.key,
    required this.overspend,
    required this.budget,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
                  'Budget dépassé de ${DashboardHelpers.formatMad(overspend)}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.red,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'La limite du mois est de ${DashboardHelpers.formatMad(budget)}.',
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
