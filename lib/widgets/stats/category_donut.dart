import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../models/stats_models.dart';
import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';
import '../dashboard/panel.dart';

/// Anneau de répartition du mois par catégorie, avec sa légende.
class CategoryDonut extends StatelessWidget {
  final List<DonutSlice> slices; // non vide, déjà triées
  final double total;

  const CategoryDonut({super.key, required this.slices, required this.total});

  static Color colorOf(DonutSlice slice) => slice.isGroup
      ? const Color(0xFFB9C2D0)
      : DashboardHelpers.categoryColor(slice.label);

  @override
  Widget build(BuildContext context) {
    return DashboardPanel(
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 132,
            height: 132,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 42,
                    startDegreeOffset: -90,
                    pieTouchData: PieTouchData(enabled: false),
                    sections: <PieChartSectionData>[
                      for (final DonutSlice s in slices)
                        PieChartSectionData(
                          value: s.amountMad,
                          color: colorOf(s),
                          radius: 22,
                          showTitle: false,
                        ),
                    ],
                  ),
                ),
                Text(
                  DashboardHelpers.formatMad(total, withSuffix: false),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (final DonutSlice s in slices) _legendLine(s),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendLine(DonutSlice s) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: colorOf(s),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              s.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.ink),
            ),
          ),
          Text(
            DashboardHelpers.percentLabel(s.share),
            style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
