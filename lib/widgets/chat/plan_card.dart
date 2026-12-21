import 'package:flutter/material.dart';

import '../../services/budget_planner_service.dart';
import '../../services/chatbot_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';

/// Carte de proposition de répartition du budget.
///
/// Active : boutons −/+ par ligne, « Valider » (seulement à 100 %) et
/// « Annuler ». Inactive : lecture seule avec son état (appliquée,
/// annulée, remplacée). Rien n'est enregistré par la carte elle-même :
/// elle appelle [onConfirm], qui passe par la confirmation du chatbot.
class PlanCard extends StatelessWidget {
  final BudgetPlan plan;
  final bool active;

  /// État d'une carte inactive (« Appliquée », « Annulée », « Remplacée »).
  final String? status;

  /// Budget mensuel déjà défini pour le mois du plan, ou null.
  final double? currentMonthlyBudget;

  /// Nombre de limites par catégorie déjà définies pour ce mois.
  final int existingLimits;

  /// Case « Mettre aussi le budget du mois à … » (décochée par défaut).
  final bool replaceMonthly;
  final ValueChanged<bool>? onReplaceMonthlyChanged;

  final void Function(int index, int delta)? onAdjust;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;

  /// Vrai pendant l'enregistrement (boutons désactivés).
  final bool busy;

  const PlanCard({
    super.key,
    required this.plan,
    required this.active,
    this.status,
    this.currentMonthlyBudget,
    this.existingLimits = 0,
    this.replaceMonthly = false,
    this.onReplaceMonthlyChanged,
    this.onAdjust,
    this.onConfirm,
    this.onCancel,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final int total = plan.totalPercent;
    final bool valid = plan.isValid;
    final String totalText = valid
        ? 'Total : 100 %'
        : total < 100
        ? 'Total : $total % (il manque ${100 - total} %)'
        : 'Total : $total % (${total - 100} % de trop)';
    final double? current = currentMonthlyBudget;
    final bool monthlyDiffers =
        current != null &&
        (current * 100).round() != (plan.totalMad * 100).round();

    // Material (et non un simple fond) : la case à cocher y dessine son
    // effet de toucher.
    return Material(
      key: const Key('plan-card'),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: active ? AppColors.blue.withAlpha(90) : AppColors.line,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Répartition de ${DashboardHelpers.formatMad(plan.totalMad)}'
                    ' · ${DashboardHelpers.monthLabel(plan.month)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                if (status != null)
                  Text(
                    status!,
                    key: const Key('plan-status'),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            const Text(
              '$kSimulationLabel · $kIllustrativeLabel',
              style: TextStyle(fontSize: 10, color: AppColors.muted),
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < plan.lines.length; i++) _line(i, plan.lines[i]),
            const Divider(height: 14, color: AppColors.divider),
            Text(
              totalText,
              key: const Key('plan-total'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: valid ? AppColors.green : AppColors.red,
              ),
            ),
            if (active) ...<Widget>[
              const SizedBox(height: 6),
              if (current == null)
                _info(
                  'Le budget du mois sera fixé à '
                  '${DashboardHelpers.formatMad(plan.totalMad)}.',
                ),
              if (existingLimits > 0)
                _info(
                  'Remplacera ${existingLimits == 1 ? 'la limite déjà définie' : 'les $existingLimits limites déjà définies'} '
                  'pour ce mois.',
                ),
              if (monthlyDiffers)
                CheckboxListTile(
                  key: const Key('plan-replace-monthly'),
                  value: replaceMonthly,
                  onChanged: busy
                      ? null
                      : (bool? v) => onReplaceMonthlyChanged?.call(v ?? false),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    'Mettre aussi le budget du mois à '
                    '${DashboardHelpers.formatMad(plan.totalMad)} '
                    '(actuel : ${DashboardHelpers.formatMad(current)})',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  TextButton(
                    key: const Key('plan-cancel'),
                    onPressed: busy ? null : onCancel,
                    child: const Text('Annuler'),
                  ),
                  const SizedBox(width: 6),
                  FilledButton(
                    key: const Key('plan-confirm'),
                    onPressed: busy || !valid ? null : onConfirm,
                    child: Text(busy ? 'Enregistrement…' : 'Valider'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _line(int index, PlanLine line) {
    final bool canAdjust = active && !busy && onAdjust != null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              line.label,
              style: TextStyle(
                fontSize: 12,
                fontStyle: line.isReserve ? FontStyle.italic : null,
                color: AppColors.ink,
              ),
            ),
          ),
          if (canAdjust)
            _stepButton(
              Key('plan-minus-$index'),
              Icons.remove_rounded,
              line.percent > 0
                  ? () => onAdjust!(index, -BudgetPlannerService.step)
                  : null,
            ),
          SizedBox(
            width: 40,
            child: Text(
              '${line.percent} %',
              key: Key('plan-percent-$index'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          if (canAdjust)
            _stepButton(
              Key('plan-plus-$index'),
              Icons.add_rounded,
              line.percent < 100
                  ? () => onAdjust!(index, BudgetPlannerService.step)
                  : null,
            ),
          SizedBox(
            width: 92,
            child: Text(
              DashboardHelpers.formatMad(line.amountMad),
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12, color: AppColors.ink),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepButton(Key key, IconData icon, VoidCallback? onPressed) {
    return IconButton(
      key: key,
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
      color: AppColors.blue,
    );
  }

  Widget _info(String text) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Text(
      text,
      style: const TextStyle(fontSize: 11, height: 1.4, color: AppColors.muted),
    ),
  );
}
