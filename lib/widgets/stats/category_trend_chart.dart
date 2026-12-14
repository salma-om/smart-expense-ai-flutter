import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../models/stats_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';
import '../dashboard/panel.dart';

/// Évolution sur plusieurs mois d'une catégorie choisie dans une liste.
class CategoryTrendChart extends StatelessWidget {
  final List<String> categories; // choix possibles, non vide
  final String category; // catégorie affichée
  final List<TrendPoint> points; // du plus ancien au plus récent
  final ValueChanged<String> onCategoryChanged;

  const CategoryTrendChart({
    super.key,
    required this.categories,
    required this.category,
    required this.points,
    required this.onCategoryChanged,
  });

  @override
  Widget build(BuildContext context) {
    final Color color = DashboardHelpers.categoryColor(category);
    final double maxY = points.fold<double>(
      0,
      (double m, TrendPoint p) => p.totalMad > m ? p.totalMad : m,
    );

    return DashboardPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DropdownButton<String>(
            key: const Key('trend-category'),
            value: category,
            isExpanded: true,
            underline: const SizedBox.shrink(),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
            items: <DropdownMenuItem<String>>[
              for (final String c in categories)
                DropdownMenuItem<String>(value: c, child: Text(c)),
            ],
            onChanged: (String? value) {
              if (value != null) onCategoryChanged(value);
            },
          ),
          const SizedBox(height: 10),
          Semantics(
            label:
                'Évolution de $category : '
                '${points.map(_spoken).join(', ')}',
            child: SizedBox(
              height: 170,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: (points.length - 1).toDouble(),
                  minY: 0,
                  // Marge au-dessus du point le plus haut (1 si tout vaut 0).
                  maxY: maxY == 0 ? 1 : maxY * 1.2,
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) =>
                        const FlLine(color: AppColors.divider, strokeWidth: 1),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: const AxisTitles(),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        reservedSize: 24,
                        getTitlesWidget: _bottomTitle,
                      ),
                    ),
                  ),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => AppColors.ink,
                      getTooltipItems: (List<LineBarSpot> spots) =>
                          <LineTooltipItem>[
                            for (final LineBarSpot s in spots)
                              LineTooltipItem(
                                DashboardHelpers.formatMad(s.y),
                                const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                    ),
                  ),
                  lineBarsData: <LineChartBarData>[
                    LineChartBarData(
                      spots: <FlSpot>[
                        for (int i = 0; i < points.length; i++)
                          FlSpot(i.toDouble(), points[i].totalMad),
                      ],
                      color: color,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      preventCurveOverShooting: true,
                      isCurved: true,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: color.withAlpha(30),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomTitle(double value, TitleMeta meta) {
    final int i = value.round();
    if (i < 0 || i >= points.length || value != i.toDouble()) {
      return const SizedBox.shrink();
    }
    return SideTitleWidget(
      meta: meta,
      child: Text(
        DashboardHelpers.monthShortLabel(points[i].period.key),
        style: const TextStyle(fontSize: 9.5, color: AppColors.muted),
      ),
    );
  }

  static String _spoken(TrendPoint p) =>
      '${DashboardHelpers.monthLabel(p.period.key)} '
      '${DashboardHelpers.formatMad(p.totalMad)}';
}
