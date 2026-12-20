import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class StatsEmptyState extends StatelessWidget {
  final String message;
  final IconData icon;

  const StatsEmptyState({
    super.key,
    required this.message,
    this.icon = Icons.pie_chart_outline_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        children: <Widget>[
          Icon(icon, size: 30, color: AppColors.muted),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
