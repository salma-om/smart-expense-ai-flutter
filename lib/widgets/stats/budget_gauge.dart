import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';
import '../dashboard/panel.dart';

/// Jauge « budget du mois » : dépensé / budget, avec alerte en cas de
/// dépassement. C'est la seule alerte budget de l'écran Statistiques.
class BudgetGauge extends StatelessWidget {
  final bool hasBudget;
  final double budget;
  final double spent;

  /// Budget - dépensé, négatif en cas de dépassement.
  final double remaining;

  /// Part consommée (1 = 100 %), null si le budget vaut 0.
  final double? ratio;
  final bool isOver;
  final VoidCallback? onOpenSettings;

  const BudgetGauge({
    super.key,
    required this.hasBudget,
    required this.budget,
    required this.spent,
    required this.remaining,
    required this.ratio,
    required this.isOver,
    this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    if (!hasBudget) return _undefined();

    // Budget à 0 avec des dépenses : barre pleine, en rouge.
    final double shown = ratio ?? (isOver ? 1.01 : 0);
    final Color color = DashboardHelpers.budgetColor(shown);

    return DashboardPanel(
      key: const Key('budget-gauge'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Budget du mois',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (ratio != null)
                Text(
                  DashboardHelpers.percentLabel(ratio!),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: DashboardHelpers.clamp01(shown),
              minHeight: 8,
              backgroundColor: AppColors.rail,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${DashboardHelpers.formatMad(spent)} dépensés sur '
            '${DashboardHelpers.formatMad(budget)}',
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
          if (!isOver) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'Reste : ${DashboardHelpers.formatMad(remaining)}',
              key: const Key('budget-remaining'),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.green,
              ),
            ),
          ],
          if (isOver) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              key: const Key('budget-over'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.redSoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.redLine),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: AppColors.red,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Budget dépassé de '
                      '${DashboardHelpers.formatMad(-remaining)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.red,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Aucun budget pour ce mois : message et lien vers Paramètres.
  Widget _undefined() {
    return DashboardPanel(
      key: const Key('budget-undefined'),
      child: Row(
        children: <Widget>[
          const Icon(Icons.savings_outlined, size: 20, color: AppColors.muted),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Budget non défini',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
          if (onOpenSettings != null)
            TextButton(
              onPressed: onOpenSettings,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.blue,
                textStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Paramètres'),
            ),
        ],
      ),
    );
  }
}
