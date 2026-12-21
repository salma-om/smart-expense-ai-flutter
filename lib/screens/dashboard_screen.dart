import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/budget_status.dart';
import '../models/category_total.dart';
import '../models/expense.dart';
import '../models/stats_models.dart';
import '../providers/expense_provider.dart';
import '../services/expense_calculator.dart';
import '../theme/app_theme.dart';
import '../utils/dashboard_helpers.dart';
import '../widgets/category_limit_badge.dart';
import '../widgets/dashboard/budget_alert.dart';
import '../widgets/dashboard/budget_card.dart';
import '../widgets/dashboard/category_item.dart';
import '../widgets/dashboard/month_selector.dart';
import '../widgets/dashboard/recent_expenses.dart';
import '../widgets/dashboard/summary_card.dart';

class DashboardScreen extends StatelessWidget {
  final VoidCallback? onSeeAllCategories; 
  final VoidCallback? onOpenSettings; 
  final VoidCallback? onSeeAllExpenses; 
  final ValueChanged<Expense>? onEditExpense; 

  const DashboardScreen({
    super.key,
    this.onSeeAllCategories,
    this.onOpenSettings,
    this.onSeeAllExpenses,
    this.onEditExpense,
  });

  @override
  Widget build(BuildContext context) {
    final ExpenseProvider provider = context.watch<ExpenseProvider>();

    // Valeurs du mois, calculées par le provider.
    final String month = provider.selectedMonth;
    final String monthLabel = DashboardHelpers.monthLabel(month);
    final double budget = provider.budgetFor(month);
    final double spent = provider.spentIn(month);
    final double remaining = provider.remaining(month);
    final double ratio = provider.percentUsed(month);
    final double overspend = provider.overspendAmount(month);
    final BudgetStatus status = provider.statusFor(month);
    final int daysLeft = provider.daysLeftInMonth(month);
    final List<CategoryTotal> categories = provider.byCategory(month);
    final List<Expense> recent = provider.recentIn(month);
    // Limites par catégorie créées avec l'Assistant (vide sinon).
    final List<CategoryLimitStatus> limits = categoryLimitStatuses(
      provider.allExpenses,
      StatsPeriod.fromKey(month),
      provider.categoryBudgetsFor(month),
    );
    final ({String title, String message}) advice = _advice(
      status,
      remaining,
      overspend,
      daysLeft,
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'Tableau de bord',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1,
                      color: context.colors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                    Text(
                      'Un regard clair sur tes dépenses.',
                    style: TextStyle(fontSize: 12, color: context.colors.muted),

                    ),

                const SizedBox(height: 23),

                  // Mois et année.
                  MonthSelector(
                    monthKey: month,
                    onChanged: provider.selectMonth,
                  ),
                  const SizedBox(height: 12),

                  // Budget du mois.
                  BudgetCard(
                    monthLabel: monthLabel,
                    budget: budget,
                    spent: spent,
                    remaining: remaining,
                    ratio: ratio,
                    hasBudget: provider.hasBudget(month),
                    status: status,
                  ),
                  const SizedBox(height: 12),

                  // Quatre tuiles : total, reste, nombre de dépenses, reste/jour.
                  SummaryCard(
                    tiles: <StatTile>[
                      StatTile(
                        icon: Icons.south_east_rounded,
                        color: context.colors.red,
                        label: 'Total dépensé',
                        value: DashboardHelpers.formatMad(
                          spent,
                          withSuffix: false,
                        ),
                        suffix: 'MAD',
                      ),
                      StatTile(
                        icon: remaining < 0
                            ? Icons.warning_amber_rounded
                            : Icons.savings_rounded,
                        color: remaining < 0
                            ? context.colors.red
                            : context.colors.green,
                        label: 'Reste estimé',
                        value: DashboardHelpers.formatMad(
                          remaining,
                          withSuffix: false,
                        ),
                        suffix: 'MAD',
                      ),
                      StatTile(
                        icon: Icons.receipt_long_rounded,
                        color: context.colors.muted,
                        label: 'Dépenses',
                        value: '${provider.inMonth(month).length}',
                        suffix: 'ce mois',
                      ),
                      StatTile(
                        icon: Icons.savings_rounded,
                        color: context.colors.green,
                        label: daysLeft > 0
                            ? 'Reste par jour'
                            : 'Reste en fin de mois',
                        value: daysLeft > 0
                            ? DashboardHelpers.formatMad(
                                provider.dailyEstimate(month),
                                withSuffix: false,
                              )
                            : '—',
                        suffix: daysLeft > 0 ? 'MAD' : null,
                      ),
                    ],
                  ),

                  // Alerte seulement si le budget est dépassé.
                  if (status == BudgetStatus.over) ...<Widget>[
                    const SizedBox(height: 12),
                    BudgetAlertBanner(overspend: overspend, budget: budget),
                  ],

                  // Alerte par catégorie : seulement si une limite est dépassée.
                  if (limits.any((CategoryLimitStatus s) => s.isOver))
                    ...<Widget>[
                      const SizedBox(height: 12),
                      CategoryLimitsAlert(statuses: limits),
                    ],

                  // Conseil (sert aussi d'état vide).
                  const SizedBox(height: 12),
                  _AdviceCard(
                    status: status,
                    title: advice.title,
                    message: advice.message,
                    onAction: status == BudgetStatus.noBudget
                        ? onOpenSettings
                        : null,
                  ),

                  // Catégories du mois.
                  TopCategoriesCard(
                    categories: categories,
                    total: spent,
                    monthLabel: monthLabel,
                    onSeeAll: onSeeAllCategories,
                    limits: <String, CategoryLimitStatus>{
                      for (final CategoryLimitStatus s in limits) s.category: s,
                    },
                  ),

                  // Dernières dépenses du mois (tap = modification).
                  RecentExpensesCard(
                    expenses: recent,
                    monthLabel: monthLabel,
                    onSeeAll: onSeeAllExpenses,
                    onExpenseTap: onEditExpense,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Conseil affiché sous les tuiles, selon le statut du budget.
  ({String title, String message}) _advice(
    BudgetStatus status,
    double remaining,
    double overspend,
    int daysLeft,
  ) {
    final String rest = DashboardHelpers.formatMad(remaining);

    return switch (status) {
      BudgetStatus.noBudget => (
        title: 'Commence par un budget',
        message: 'Définis une limite mensuelle pour suivre tes dépenses.',
      ),
      BudgetStatus.over => (
        title: 'Budget dépassé',
        message: 'Dépassement de ${DashboardHelpers.formatMad(overspend)}.',
      ),
      BudgetStatus.warning => (
        title: 'Attention à la fin du mois',
        message: daysLeft > 0
            ? 'Il reste $rest pour $daysLeft jours.'
            : 'Il restait $rest à la clôture.',
      ),
      BudgetStatus.safe => (
        title: daysLeft > 0 ? 'Tu es sur la bonne voie' : 'Mois clôturé',
        message: daysLeft > 0
            ? 'Il reste $rest pour $daysLeft jours.'
            : 'Reste final : $rest.',
      ),
    };
  }
}

/// Carte conseil : la couleur de fond suit le statut du budget.
class _AdviceCard extends StatelessWidget {
  final BudgetStatus status;
  final String title;
  final String message;
  final VoidCallback? onAction;

  const _AdviceCard({
    required this.status,
    required this.title,
    required this.message,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final Color accent = switch (status) {
      BudgetStatus.noBudget => context.colors.blue,
      BudgetStatus.safe => context.colors.green,
      BudgetStatus.warning => context.colors.orange,
      BudgetStatus.over => context.colors.red,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accent.withAlpha(12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withAlpha(45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: context.colors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: context.colors.muted,
            ),
          ),
          if (onAction != null) ...<Widget>[
            const SizedBox(height: 10),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                backgroundColor: AppColors.blue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Définir un budget'),
            ),
          ],
        ],
      ),
    );
  }
}
