import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/category_total.dart';
import '../../models/month_summary.dart';
import '../../providers/expense_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';

/// Écran Statistiques : totaux par catégorie du mois en cours et évolution
/// sur les 4 derniers mois.
///
/// Tous les agrégats ([CategoryTotal], [MonthSummary]) sont calculés par
/// [ExpenseProvider] ; cette page ne fait que les afficher.
class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Écoute : recalcul et affichage automatiques à chaque mutation.
    final ExpenseProvider provider = context.watch<ExpenseProvider>();

    final String monthKey = ExpenseProvider.monthKeyOf(DateTime.now());
    final List<CategoryTotal> categories = provider.byCategory(monthKey);
    final List<MonthSummary> summaries = provider.summariesFor(4);

    // État vide : aucune dépense n'a jamais été saisie.
    if (provider.expenses.isEmpty) {
      return const Scaffold(
        appBar: _StatisticsAppBar(),
        body: _EmptyStatistics(),
      );
    }

    return Scaffold(
      appBar: const _StatisticsAppBar(),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          // --- Totaux par catégorie du mois en cours --------------------
          Text(
            'Total par catégorie · ${DashboardHelpers.monthLabel(monthKey)}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          if (categories.isEmpty)
            const _InfoBox(
              icon: Icons.info_outline_rounded,
              message: 'Aucune dépense sur ce mois.',
            )
          else
            for (final CategoryTotal category in categories)
              _CategoryStat(data: category),
          const SizedBox(height: 24),

          // --- Évolution sur 4 mois -------------------------------------
          const Text(
            'Évolution sur 4 mois',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          for (final MonthSummary summary in summaries)
            _MonthStat(summary: summary),
        ],
      ),
    );
  }
}

/// Barre d'application commune à tous les états de la page.
class _StatisticsAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _StatisticsAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(title: const Text('Statistiques'));
  }
}

/// État vide informatif (pas de graphique vide).
class _EmptyStatistics extends StatelessWidget {
  const _EmptyStatistics();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.bar_chart_rounded, size: 40, color: AppColors.muted),
            SizedBox(height: 12),
            Text(
              'Aucune donnée pour le moment',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Ajoute une dépense pour voir apparaître tes totaux par '
              'catégorie et l\'évolution sur 4 mois.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Encadré d'information simple.
class _InfoBox extends StatelessWidget {
  final IconData icon;
  final String message;

  const _InfoBox({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 16, color: AppColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Une catégorie : nom, montant, part du mois et barre proportionnelle.
class _CategoryStat extends StatelessWidget {
  /// Agrégat déjà calculé par le provider (montant + part).
  final CategoryTotal data;

  const _CategoryStat({required this.data});

  @override
  Widget build(BuildContext context) {
    final Color color = DashboardHelpers.categoryColor(data.category);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 15,
                backgroundColor: color.withAlpha(26),
                child: Icon(
                  DashboardHelpers.categoryIcon(data.category),
                  size: 16,
                  color: color,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  data.category,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Text(
                DashboardHelpers.formatMad(data.amountMad),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: DashboardHelpers.clamp01(data.share),
              minHeight: 6,
              backgroundColor: AppColors.rail,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${DashboardHelpers.percentLabel(data.share)} du mois',
              style: const TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Un mois : libellé, montant dépensé, part du budget et barre.
class _MonthStat extends StatelessWidget {
  /// Résumé déjà calculé par le provider.
  final MonthSummary summary;

  const _MonthStat({required this.summary});

  @override
  Widget build(BuildContext context) {
    final bool hasBudget = summary.budget > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  DashboardHelpers.monthLabel(summary.monthKey),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Text(
                DashboardHelpers.formatMad(summary.spent),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: DashboardHelpers.clamp01(summary.ratio),
              minHeight: 6,
              backgroundColor: AppColors.rail,
              valueColor: AlwaysStoppedAnimation<Color>(
                hasBudget
                    ? DashboardHelpers.budgetColor(summary.ratio)
                    : AppColors.rail,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              hasBudget
                  ? '${DashboardHelpers.percentLabel(summary.ratio)} du budget'
                  : 'Aucun budget défini',
              style: const TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}
