import 'package:flutter/material.dart';

import '../../services/stats_insights.dart';
import '../../theme/app_theme.dart';
import '../../utils/stats_format.dart';
import '../dashboard/panel.dart';

/// Observations générées par règles locales. L'étiquette
/// « simulation locale » est toujours visible (cahier des charges).
class ObservationsCard extends StatelessWidget {
  final List<Observation> observations;
  final String referenceLabel; // mois de référence, « Novembre 2026 »

  const ObservationsCard({
    super.key,
    required this.observations,
    required this.referenceLabel,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            key: const Key('simulation-label'),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.blueSoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'simulation locale',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.blue,
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (observations.isEmpty)
            const Text(
              'Aucune variation notable par rapport au mois de référence.',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            )
          else
            for (final Observation o in observations) _line(o),
        ],
      ),
    );
  }

  Widget _line(Observation o) {
    final (IconData icon, Color color) = switch (o.rule) {
      ObservationRule.totalUp ||
      ObservationRule.categoryUp => (Icons.trending_up_rounded, AppColors.red),
      ObservationRule.totalDown || ObservationRule.categoryDown => (
        Icons.trending_down_rounded,
        AppColors.green,
      ),
      ObservationRule.categoryNew => (
        Icons.fiber_new_rounded,
        AppColors.orange,
      ),
      ObservationRule.dominant => (Icons.pie_chart_rounded, AppColors.blue),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              observationText(o, referenceLabel: referenceLabel),
              style: const TextStyle(fontSize: 12, color: AppColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}
