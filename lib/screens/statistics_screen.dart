import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category_total.dart';
import '../models/expense.dart';
import '../models/stats_models.dart';
import '../providers/expense_provider.dart';
import '../services/chart_data.dart';
import '../services/expense_calculator.dart';
import '../services/stats_calculator.dart';
import '../services/stats_insights.dart';
import '../theme/app_theme.dart';
import '../utils/dashboard_helpers.dart';
import '../widgets/category_limit_badge.dart';
import '../widgets/dashboard/month_selector.dart';
import '../widgets/dashboard/panel.dart';
import '../widgets/dashboard/section_header.dart';
import '../widgets/stats/budget_gauge.dart';
import '../widgets/stats/category_donut.dart';
import '../widgets/stats/category_expenses_sheet.dart';
import '../widgets/stats/category_totals_card.dart';
import '../widgets/stats/category_trend_chart.dart';
import '../widgets/stats/comparison_card.dart';
import '../widgets/stats/observations_card.dart';
import '../widgets/stats/period_total_card.dart';
import '../widgets/stats/stats_empty_state.dart';
import '../widgets/stats/stats_highlights.dart';

/// Écran Statistiques : totaux du mois par catégorie et comparaison avec
/// un autre mois. Les dépenses viennent d'ExpenseProvider (déjà limitées à
/// l'utilisateur connecté) ; tous les calculs sont dans stats_calculator.
/// `context.watch` reconstruit l'écran après chaque ajout, modification
/// ou suppression.
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key, this.onOpenSettings});

  /// Ouvre l'onglet Paramètres (lien « Budget non défini »).
  final VoidCallback? onOpenSettings;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  /// Mois analysé (« 2026-12 »), le mois courant par défaut.
  String _monthKey = ExpenseProvider.monthKeyOf(DateTime.now());

  /// Mois de référence choisi à la main ; null = le mois précédent.
  String? _referenceKey;

  /// Catégorie de la courbe d'évolution ; null = la dominante du mois.
  String? _trendCategory;

  /// Nombre de mois de la courbe d'évolution.
  static const int _trendMonths = 6;

  String get _effectiveReferenceKey =>
      _referenceKey ?? DashboardHelpers.previousMonthKey(_monthKey);

  @override
  Widget build(BuildContext context) {
    final ExpenseProvider provider = context.watch<ExpenseProvider>();
    final List<Expense> all = provider.allExpenses;

    final StatsPeriod period = StatsPeriod.fromKey(_monthKey);
    final StatsPeriod reference = StatsPeriod.fromKey(_effectiveReferenceKey);
    final List<Expense> inPeriod = filterByPeriod(all, period);
    final double total = totalOf(inPeriod);
    final List<CategoryTotal> categories = totalsByCategory(inPeriod);
    final PeriodComparison comparison = comparePeriods(all, reference, period);
    final double budget = provider.budgetFor(_monthKey);
    final Expense? largest = largestExpense(inPeriod);
    final String monthLabel = DashboardHelpers.monthLabel(_monthKey);
    final List<String> trendChoices = trendCategories(
      all,
      period,
      months: _trendMonths,
    );
    final String? trendCategory = _pickTrendCategory(trendChoices, categories);
    // Limites par catégorie (Assistant) : mêmes calculs que le chatbot.
    final List<CategoryLimitStatus> limits = categoryLimitStatuses(
      all,
      period,
      provider.categoryBudgetsFor(_monthKey),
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
                  const Text(
                    'Statistiques',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 14),
                  MonthSelector(
                    monthKey: _monthKey,
                    onChanged: (String key) => setState(() => _monthKey = key),
                  ),
                  const SizedBox(height: 12),
                  PeriodTotalCard(
                    total: total,
                    count: inPeriod.length,
                    monthLabel: monthLabel,
                  ),
                  const SizedBox(height: 12),
                  BudgetGauge(
                    hasBudget: provider.hasBudget(_monthKey),
                    budget: budget,
                    spent: total,
                    remaining: remainingBudget(total, budget),
                    ratio: budgetRatio(total, budget),
                    isOver: isOverBudget(total, budget),
                    onOpenSettings: widget.onOpenSettings,
                  ),
                  if (limits.any((CategoryLimitStatus s) => s.isOver))
                    ...<Widget>[
                      const SizedBox(height: 12),
                      CategoryLimitsAlert(statuses: limits),
                    ],
                  if (categories.isNotEmpty && largest != null) ...<Widget>[
                    const SizedBox(height: 12),
                    StatsHighlights(
                      dominant: categories.first,
                      largest: largest,
                    ),
                  ],
                  const SectionHeader(title: 'Par catégorie'),
                  CategoryTotalsCard(
                    categories: categories,
                    total: total,
                    limits: <String, CategoryLimitStatus>{
                      for (final CategoryLimitStatus s in limits) s.category: s,
                    },
                    onCategoryTap: (String category) => showCategoryExpenses(
                      context,
                      category: category,
                      monthLabel: monthLabel,
                      expenses: expensesInCategory(inPeriod, category),
                    ),
                  ),
                  if (categories.isNotEmpty) ...<Widget>[
                    const SectionHeader(title: 'Répartition'),
                    CategoryDonut(
                      slices: donutSlices(categories),
                      total: total,
                    ),
                  ],
                  const SectionHeader(
                    title: 'Évolution d\'une catégorie',
                    trailing: '$_trendMonths mois',
                  ),
                  if (trendCategory == null)
                    const DashboardPanel(
                      child: StatsEmptyState(
                        icon: Icons.show_chart_rounded,
                        message: 'Aucune dépense sur les 6 derniers mois.',
                      ),
                    )
                  else
                    CategoryTrendChart(
                      categories: trendChoices,
                      category: trendCategory,
                      points: categoryTrend(
                        all,
                        trendCategory,
                        period,
                        months: _trendMonths,
                      ),
                      onCategoryChanged: (String c) =>
                          setState(() => _trendCategory = c),
                    ),
                  SectionHeader(
                    title: 'Comparaison',
                    action: _referenceKey == null
                        ? null
                        : TextButton(
                            key: const Key('reference-reset'),
                            onPressed: () =>
                                setState(() => _referenceKey = null),
                            child: const Text('Mois précédent'),
                          ),
                  ),
                  const Text(
                    'Comparer avec',
                    style: TextStyle(fontSize: 11, color: AppColors.muted),
                  ),
                  const SizedBox(height: 6),
                  KeyedSubtree(
                    key: const Key('reference-selector'),
                    child: MonthSelector(
                      monthKey: _effectiveReferenceKey,
                      onChanged: (String key) =>
                          setState(() => _referenceKey = key),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ComparisonCard(
                    comparison: comparison,
                    labelA: DashboardHelpers.monthLabel(_effectiveReferenceKey),
                    labelB: monthLabel,
                  ),
                  const SectionHeader(title: 'Observations'),
                  ObservationsCard(
                    observations: buildObservations(comparison, categories),
                    referenceLabel: DashboardHelpers.monthLabel(
                      _effectiveReferenceKey,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Catégorie choisie si elle existe encore sur la fenêtre, sinon la
  /// dominante du mois, sinon la plus coûteuse de la fenêtre.
  String? _pickTrendCategory(
    List<String> choices,
    List<CategoryTotal> monthTotals,
  ) {
    if (choices.isEmpty) return null;
    if (choices.contains(_trendCategory)) return _trendCategory;
    if (monthTotals.isNotEmpty &&
        choices.contains(monthTotals.first.category)) {
      return monthTotals.first.category;
    }
    return choices.first;
  }
}
