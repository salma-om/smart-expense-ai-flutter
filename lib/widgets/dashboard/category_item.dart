import 'package:flutter/material.dart';

import '../../models/category_total.dart';
import '../../services/expense_calculator.dart';
import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';
import '../category_limit_badge.dart';
import 'panel.dart';
import 'section_header.dart';

/// Ligne d'une catégorie : icône, nom, montant, pourcentage et rail.
class CategoryRow extends StatelessWidget {
  final CategoryTotal data; // valeurs déjà calculées par le provider

  /// Limite de la catégorie (planification du budget), ou null.
  final CategoryLimitStatus? limit;

  const CategoryRow({super.key, required this.data, this.limit});

  @override
  Widget build(BuildContext context) {
    final Color color = DashboardHelpers.categoryColor(data.category);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: <Widget>[
          // Pastille teintée de la catégorie.
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withAlpha(26),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              DashboardHelpers.categoryIcon(data.category),
              size: 18,
              color: color,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        data.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    // Montant puis pourcentage.
                    Text.rich(
                      TextSpan(
                        children: <InlineSpan>[
                          TextSpan(
                            text: DashboardHelpers.formatMad(data.amountMad),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          TextSpan(
                            // Pourcentage calculé par le provider :
                            // la somme de la liste fait 100 %.
                            text: '  ${data.percentText}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: DashboardHelpers.clamp01(data.share),
                    minHeight: 5,
                    backgroundColor: AppColors.rail,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
                if (limit != null) ...<Widget>[
                  const SizedBox(height: 5),
                  CategoryLimitBadge(status: limit!),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Section « Catégories principales » : toutes les catégories du mois.
/// Avec le pied « Total », la somme affichée égale exactement le total du mois.
class TopCategoriesCard extends StatelessWidget {
  final List<CategoryTotal> categories;
  final double total; // total du mois (ExpenseProvider.spentIn)
  final String monthLabel; // « Décembre 2026 »
  final VoidCallback? onSeeAll; // vers Statistiques

  /// Limites par catégorie du mois (catégorie -> état), vide par défaut.
  final Map<String, CategoryLimitStatus> limits;

  const TopCategoriesCard({
    super.key,
    required this.categories,
    required this.total,
    required this.monthLabel,
    this.onSeeAll,
    this.limits = const <String, CategoryLimitStatus>{},
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionHeader(
          title: 'Catégories principales',
          trailing: monthLabel,
          action: onSeeAll == null
              ? null
              : TextButton(
                  onPressed: onSeeAll,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: AppColors.blue,
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Détails'),
                ),
        ),
        DashboardPanel(
          child: categories.isEmpty
              ? const _CategoriesEmptyState()
              : Column(
                  children: <Widget>[
                    for (int i = 0; i < categories.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(height: 2),
                      CategoryRow(
                        data: categories[i],
                        limit: limits[categories[i].category],
                      ),
                    ],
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
        ),
      ],
    );
  }
}

/// Message affiché quand aucune dépense n'existe sur le mois.
class _CategoriesEmptyState extends StatelessWidget {
  const _CategoriesEmptyState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Column(
        children: <Widget>[
          Icon(
            Icons.pie_chart_outline_rounded,
            size: 30,
            color: AppColors.muted,
          ),
          SizedBox(height: 8),
          Text(
            'Aucune dépense sur ce mois.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
