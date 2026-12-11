import 'package:flutter/material.dart';

import '../../models/budget_status.dart';
import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';

/// Carte « Budget du mois » : montant, total dépensé, rail, % utilisé.
class BudgetCard extends StatelessWidget {
  final String monthLabel; // « Décembre 2026 »
  final double budget; // 0 si aucun budget
  final double spent;
  final double remaining; // négatif si dépassement
  final double ratio; // part utilisée, entre 0 et 1
  final bool hasBudget;
  final BudgetStatus status; // seuils 80 % / 100 %, calculés par le provider

  const BudgetCard({
    super.key,
    required this.monthLabel,
    required this.budget,
    required this.spent,
    required this.remaining,
    required this.ratio,
    required this.hasBudget,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final bool over = status == BudgetStatus.over;

    return Container(
      padding: const EdgeInsets.fromLTRB(23, 22, 23, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: <Color>[AppColors.navy, AppColors.navyDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.navy.withAlpha(46),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Budget du mois · $monthLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFCFDDF5),
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _StatusChip(status: status),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    hasBudget
                        ? DashboardHelpers.formatMad(budget, withSuffix: false)
                        : 'À définir',
                    style: TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -1.9,
                      height: 1.15,
                      color: over ? const Color(0xFFFFC7D2) : Colors.white,
                    ),
                  ),
                ),
              ),
              if (hasBudget)
                const Padding(
                  padding: EdgeInsets.only(left: 6, bottom: 7),
                  child: Text(
                    'MAD',
                    style: TextStyle(color: Color(0xFFC2D4F4), fontSize: 14),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            hasBudget
                ? 'Total dépensé : ${DashboardHelpers.formatMad(spent)}'
                : 'Aucun budget défini pour ce mois.',
            style: const TextStyle(
              color: Color(0xFFCEDCF2),
              fontSize: 11,
              height: 1.5,
            ),
          ),
          if (over)
            Text(
              'Dépassement de ${DashboardHelpers.formatMad(-remaining)}.',
              style: const TextStyle(
                color: Color(0xFFFFB4C4),
                fontSize: 11,
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
          const SizedBox(height: 20),
          _Rail(
            value: hasBudget ? ratio : 0,
            color: hasBudget
                ? DashboardHelpers.budgetColorOnDark(ratio)
                : const Color(0x40FFFFFF),
          ),
          const SizedBox(height: 10),
          Text(
            hasBudget
                ? '${DashboardHelpers.percentLabel(ratio, decimals: 1)} utilisé'
                : 'Aucun budget défini',
            style: const TextStyle(color: Color(0xFFD8E3F7), fontSize: 11),
          ),
        ],
      ),
    );
  }
}

/// Barre de progression animée du budget consommé.
class _Rail extends StatelessWidget {
  final double value;
  final Color color;

  const _Rail({required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: DashboardHelpers.clamp01(value)),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double animated, Widget? child) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: animated,
            minHeight: 6,
            backgroundColor: const Color(0x26FFFFFF),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        );
      },
    );
  }
}

/// Petit badge du statut : « À définir », « Sous contrôle », « Vigilance », « Dépassé ».
class _StatusChip extends StatelessWidget {
  final BudgetStatus status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (String label, Color fg) = switch (status) {
      BudgetStatus.noBudget => ('À définir', const Color(0xFFCFDDF5)),
      BudgetStatus.safe => ('Sous contrôle', const Color(0xFF9FE3C8)),
      BudgetStatus.warning => ('Vigilance', const Color(0xFFFFD9A1)),
      BudgetStatus.over => ('Dépassé', const Color(0xFFFFB4C4)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0x14FFFFFF),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: const Color(0x24FFFFFF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
