import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category_total.dart';
import '../models/expense.dart';
import '../models/stats_models.dart';
import '../providers/expense_provider.dart';
import '../services/stats_calculator.dart';
import '../theme/app_theme.dart';
import '../utils/dashboard_helpers.dart';
import '../widgets/dashboard/month_selector.dart';
import '../widgets/dashboard/section_header.dart';
import '../widgets/stats/category_totals_card.dart';
import '../widgets/stats/comparison_card.dart';
import '../widgets/stats/period_total_card.dart';

/// Écran Statistiques : totaux du mois par catégorie et comparaison avec
/// un autre mois. Les dépenses viennent d'ExpenseProvider (déjà limitées à
/// l'utilisateur connecté) ; tous les calculs sont dans stats_calculator.
/// `context.watch` reconstruit l'écran après chaque ajout, modification
/// ou suppression.
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  /// Mois analysé (« 2026-12 »), le mois courant par défaut.
  String _monthKey = ExpenseProvider.monthKeyOf(DateTime.now());

  /// Mois de référence choisi à la main ; null = le mois précédent.
  String? _referenceKey;

  String get _effectiveReferenceKey =>
      _referenceKey ?? DashboardHelpers.previousMonthKey(_monthKey);

  @override
  Widget build(BuildContext context) {
    final List<Expense> all = context.watch<ExpenseProvider>().allExpenses;

    final StatsPeriod period = StatsPeriod.fromKey(_monthKey);
    final StatsPeriod reference = StatsPeriod.fromKey(_effectiveReferenceKey);
    final List<Expense> inPeriod = filterByPeriod(all, period);
    final double total = totalOf(inPeriod);
    final List<CategoryTotal> categories = totalsByCategory(inPeriod);
    final PeriodComparison comparison =
        comparePeriods(all, reference, period);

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
                    onChanged: (String key) =>
                        setState(() => _monthKey = key),
                  ),
                  const SizedBox(height: 12),
                  PeriodTotalCard(
                    total: total,
                    count: inPeriod.length,
                    monthLabel: DashboardHelpers.monthLabel(_monthKey),
                  ),
                  const SectionHeader(title: 'Par catégorie'),
                  CategoryTotalsCard(categories: categories, total: total),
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
                    labelB: DashboardHelpers.monthLabel(_monthKey),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
