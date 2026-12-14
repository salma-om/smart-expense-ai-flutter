import 'package:flutter/material.dart';

import '../../models/stats_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';
import '../../utils/stats_format.dart';
import '../dashboard/panel.dart';
import 'stats_empty_state.dart';

/// Comparaison de deux mois : référence (A) puis mois comparé (B).
/// Écart = B - A, au global puis par catégorie.
class ComparisonCard extends StatelessWidget {
  final PeriodComparison comparison;
  final String labelA; // mois de référence, « Novembre 2026 »
  final String labelB; // mois comparé, « Décembre 2026 »

  const ComparisonCard({
    super.key,
    required this.comparison,
    required this.labelA,
    required this.labelB,
  });

  @override
  Widget build(BuildContext context) {
    final PeriodComparison c = comparison;
    if (c.byCategory.isEmpty) {
      return const DashboardPanel(
        child: StatsEmptyState(
          icon: Icons.compare_arrows_rounded,
          message: 'Aucune dépense sur ces deux mois.',
        ),
      );
    }
    return DashboardPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: _total(labelA, c.totalA)),
              Expanded(child: _total(labelB, c.totalB)),
              _Delta(
                key: const Key('comparison-total-delta'),
                deltaMad: c.deltaMad,
                deltaPct: c.deltaPct,
                compared: c.totalB,
                strong: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.divider),
          for (final CategoryDelta d in c.byCategory) _CategoryLine(delta: d),
        ],
      ),
    );
  }

  Widget _total(String label, double amount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 10, color: AppColors.muted),
        ),
        const SizedBox(height: 2),
        Text(
          DashboardHelpers.formatMad(amount),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }
}

/// Une catégorie : nom, montants A → B, puis l'écart.
class _CategoryLine extends StatelessWidget {
  final CategoryDelta delta;

  const _CategoryLine({required this.delta});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  delta.category,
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
                  '${DashboardHelpers.formatMad(delta.a)} → '
                  '${DashboardHelpers.formatMad(delta.b)}',
                  style: const TextStyle(fontSize: 10, color: AppColors.muted),
                ),
              ],
            ),
          ),
          _Delta(
            deltaMad: delta.deltaMad,
            deltaPct: delta.deltaPct,
            compared: delta.b,
          ),
        ],
      ),
    );
  }
}

/// Écart en MAD et en %, aligné à droite.
class _Delta extends StatelessWidget {
  final double deltaMad;
  final double? deltaPct;
  final double compared;
  final bool strong;

  const _Delta({
    super.key,
    required this.deltaMad,
    required this.deltaPct,
    required this.compared,
    this.strong = false,
  });

  @override
  Widget build(BuildContext context) {
    // Hausse de dépense = rouge, baisse = vert, stable = neutre.
    final int cents = (deltaMad * 100).round();
    final (Color color, IconData? icon) = cents > 0
        ? (AppColors.red, Icons.arrow_upward_rounded)
        : cents < 0
        ? (AppColors.green, Icons.arrow_downward_rounded)
        : (AppColors.muted, null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) Icon(icon, size: strong ? 15 : 13, color: color),
            Text(
              deltaMadLabel(deltaMad),
              style: TextStyle(
                fontSize: strong ? 13 : 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          deltaPctLabel(deltaPct, compared: compared),
          style: TextStyle(fontSize: 10, color: color),
        ),
      ],
    );
  }
}
