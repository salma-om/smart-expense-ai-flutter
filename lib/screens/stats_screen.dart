import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category_total.dart';
import '../models/expense.dart';
import '../models/month_summary.dart';
import '../providers/expense_provider.dart';
import '../theme/app_theme.dart';
import '../utils/dashboard_helpers.dart';
import '../widgets/dashboard/category_item.dart';
import '../widgets/dashboard/month_selector.dart';
import '../widgets/dashboard/panel.dart';
import '../widgets/dashboard/section_header.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ExpenseProvider provider = context.watch<ExpenseProvider>();
    final String month = provider.selectedMonth;
    final List<CategoryTotal> categories = provider.byCategory(month);
    final List<MonthSummary> months = provider.summariesEndingAt(month);
    final Expense? biggest = provider.biggestExpenseIn(month);
    final int activeDays = provider.activeDaysIn(month);

    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 34),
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
                const SizedBox(height: 4),
                const Text(
                  'Tendances et répartition de tes dépenses.',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                _PeriodStrip(monthKey: month, onChanged: provider.selectMonth),
                const SizedBox(height: 12),
                _TotalCard(
                  monthKey: month,
                  spent: provider.spentIn(month),
                  variation: provider.variationFromPrevious(month),
                  average: provider.averagePerDay(month),
                  count: provider.inMonth(month).length,
                  ratio: provider.percentUsed(month),
                  hasBudget: provider.hasBudget(month),
                ),
                const SectionHeader(
                  title: 'Évolution sur 6 mois',
                  trailing: 'Dépensé / budget',
                ),
                DashboardPanel(
                  child: _MonthBars(
                    months: months,
                    selected: month,
                    onSelect: provider.selectMonth,
                  ),
                ),
                SectionHeader(
                  title: 'Points clés',
                  trailing: DashboardHelpers.monthShortLabel(month),
                ),
                DashboardPanel(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Column(
                    children: <Widget>[
                      _Highlight(
                        icon: Icons.pie_chart_rounded,
                        color: AppColors.blue,
                        label: 'Catégorie dominante',
                        value: categories.isEmpty ? '—' : categories.first.category,
                        trailing: categories.isEmpty
                            ? null
                            : categories.first.percentText,
                      ),
                      const Divider(height: 1, color: AppColors.divider),
                      _Highlight(
                        icon: Icons.trending_up_rounded,
                        color: AppColors.red,
                        label: 'Dépense la plus élevée',
                        value: biggest?.description ?? '—',
                        trailing: biggest == null
                            ? null
                            : DashboardHelpers.formatMad(biggest.amountMad),
                      ),
                      const Divider(height: 1, color: AppColors.divider),
                      _Highlight(
                        icon: Icons.calendar_month_rounded,
                        color: AppColors.green,
                        label: 'Jours avec dépense',
                        value: '$activeDays sur ${provider.daysInMonth(month)} jours',
                      ),
                    ],
                  ),
                ),
                SectionHeader(
                  title: 'Répartition par catégorie',
                  trailing: DashboardHelpers.monthShortLabel(month),
                ),
                DashboardPanel(
                  child: categories.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Column(
                            children: <Widget>[
                              Icon(
                                Icons.pie_chart_outline_rounded,
                                size: 30,
                                color: AppColors.muted,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Aucune dépense à répartir ce mois-ci.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          children: <Widget>[
                            for (final CategoryTotal item in categories)
                              CategoryRow(data: item),
                            const SizedBox(height: 4),
                            const Divider(height: 1, color: AppColors.divider),
                            const SizedBox(height: 10),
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
                                  DashboardHelpers.formatMad(
                                    provider.spentIn(month),
                                  ),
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
            ),
          ),
        ),
      ),
    );
  }
}

/// Période analysée : flèches, grille mois/année et retour au mois courant.
class _PeriodStrip extends StatelessWidget {
  final String monthKey;
  final ValueChanged<String> onChanged;

  const _PeriodStrip({required this.monthKey, required this.onChanged});

  Future<void> _pick(BuildContext context) async {
    final String? picked = await MonthSelector.pickMonth(context, monthKey);
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final String current = ExpenseProvider.monthKeyOf(DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: <Widget>[
              _arrow(
                key: const Key('stats-previous-month'),
                icon: Icons.chevron_left_rounded,
                tooltip: 'Mois précédent',
                onTap: () => onChanged(
                  DashboardHelpers.previousMonthKey(monthKey),
                ),
              ),
              Expanded(
                child: Tooltip(
                  message: 'Choisir un mois et une année',
                  child: InkWell(
                    key: const Key('stats-month-selector'),
                    onTap: () => _pick(context),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Text(
                            'Période analysée',
                            style: TextStyle(
                              fontSize: 9.5,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Text(
                                DashboardHelpers.monthShortLabel(monthKey),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                              const Icon(
                                Icons.expand_more_rounded,
                                size: 16,
                                color: AppColors.muted,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _arrow(
                key: const Key('stats-next-month'),
                icon: Icons.chevron_right_rounded,
                tooltip: 'Mois suivant',
                onTap: () => onChanged(DashboardHelpers.nextMonthKey(monthKey)),
              ),
            ],
          ),
        ),
        if (monthKey != current)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const Key('stats-current-month'),
              onPressed: () => onChanged(current),
              icon: const Icon(Icons.today_rounded, size: 15),
              label: const Text('Mois actuel'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.blue,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _arrow({
    required Key key,
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return IconButton(
      key: key,
      onPressed: onTap,
      icon: Icon(icon, size: 20),
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.ink,
        side: const BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        minimumSize: const Size(38, 38),
        padding: EdgeInsets.zero,
      ),
    );
  }
}

/// Hero marine : total du mois, variation et trois chiffres clés.
class _TotalCard extends StatelessWidget {
  final String monthKey;
  final double spent;
  final double? variation;
  final double average;
  final int count;
  final double ratio;
  final bool hasBudget;

  const _TotalCard({
    required this.monthKey,
    required this.spent,
    required this.variation,
    required this.average,
    required this.count,
    required this.ratio,
    required this.hasBudget,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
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
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Total dépensé · ${DashboardHelpers.monthShortLabel(monthKey)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFFCFDDF5),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _VariationChip(monthKey: monthKey, variation: variation),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    DashboardHelpers.formatMad(spent, withSuffix: false),
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -1.6,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 6, bottom: 6),
                child: Text(
                  'MAD',
                  style: TextStyle(fontSize: 13, color: Color(0xFFC2D4F4)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0x26FFFFFF)),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _MiniStat(
                  label: 'Moyenne / jour',
                  value: DashboardHelpers.formatMad(average, withSuffix: false),
                ),
              ),
              _divider(),
              Expanded(child: _MiniStat(label: 'Dépenses', value: '$count')),
              _divider(),
              Expanded(
                child: _MiniStat(
                  label: 'Budget utilisé',
                  value: hasBudget
                      ? DashboardHelpers.percentLabel(ratio, decimals: 1)
                      : '—',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _divider() => Container(
        width: 1,
        height: 28,
        color: const Color(0x26FFFFFF),
      );
}

/// Écart avec le mois précédent, avec une couleur sobre sur fond marine.
class _VariationChip extends StatelessWidget {
  final String monthKey;
  final double? variation;

  const _VariationChip({required this.monthKey, required this.variation});

  @override
  Widget build(BuildContext context) {
    final double? value = variation;
    final Color color = value == null
        ? const Color(0xFFCFDDF5)
        : value > 0
            ? const Color(0xFFFFB4C4)
            : value < 0
                ? const Color(0xFF8FE3C6)
                : const Color(0xFFCFDDF5);
    final String label = value == null
        ? 'Sans repère'
        : '${DashboardHelpers.percentLabel(value.abs(), decimals: 1)} vs '
            '${DashboardHelpers.monthShortLabel(DashboardHelpers.previousMonthKey(monthKey))}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0x14FFFFFF),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0x24FFFFFF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (value != null && value != 0) ...<Widget>[
            Icon(
              value > 0 ? Icons.north_east_rounded : Icons.south_east_rounded,
              size: 11,
              color: color,
            ),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            maxLines: 1,
            style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 9.5, color: Color(0xFFBFD0EF)),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      );
}

/// Barres mensuelles : hauteur = dépensé, trait = budget du mois.
class _MonthBars extends StatelessWidget {
  final List<MonthSummary> months;
  final String selected;
  final ValueChanged<String> onSelect;

  const _MonthBars({
    required this.months,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final double scale = math.max(
      1.0,
      months.fold<double>(
        0,
        (double max, MonthSummary m) =>
            math.max(max, math.max(m.spent, m.budget)),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: 126,
          child: Row(
            children: <Widget>[
              for (final MonthSummary item in months)
                Expanded(child: _bar(item, scale)),
            ],
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: <Widget>[
            for (final MonthSummary item in months)
              Expanded(
                child: Text(
                  DashboardHelpers.monthShortLabel(item.monthKey),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: item.monthKey == selected
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: item.monthKey == selected
                        ? AppColors.ink
                        : AppColors.muted,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        const Row(
          children: <Widget>[
            Icon(Icons.square_rounded, size: 8, color: AppColors.blue),
            SizedBox(width: 5),
            Text(
              'Dépensé',
              style: TextStyle(fontSize: 10, color: AppColors.muted),
            ),
            SizedBox(width: 16),
            SizedBox(
              width: 12,
              height: 2,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Color(0xFF9FB0CA)),
              ),
            ),
            SizedBox(width: 5),
            Text(
              'Budget',
              style: TextStyle(fontSize: 10, color: AppColors.muted),
            ),
          ],
        ),
      ],
    );
  }

  Widget _bar(MonthSummary item, double scale) {
    final bool isSelected = item.monthKey == selected;
    final double height = item.spent <= 0
        ? 2
        : (item.spent / scale * 100).clamp(4.0, 100.0).toDouble();
    final Color color = item.budget > 0 && item.spent > item.budget
        ? AppColors.red
        : isSelected
            ? AppColors.blue
            : const Color(0xFFCBD8F0);

    return InkWell(
      onTap: () => onSelect(item.monthKey),
      borderRadius: BorderRadius.circular(8),
      child: SizedBox.expand(
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: <Widget>[
            if (item.budget > 0)
              Positioned(
                left: 2,
                right: 2,
                bottom: item.budget / scale * 100,
                child: Container(height: 1.5, color: const Color(0xFF9FB0CA)),
              ),
            Container(
              width: 20,
              height: height,
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                ),
              ),
            ),
            if (isSelected)
              Positioned(
                bottom: height + 3,
                child: Text(
                  DashboardHelpers.formatMadCompact(item.spent),
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Ligne d'un point clé : icône, libellé, valeur et complément.
class _Highlight extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String? trailing;

  const _Highlight({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withAlpha(24),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: 7),
            Text(
              trailing!,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
