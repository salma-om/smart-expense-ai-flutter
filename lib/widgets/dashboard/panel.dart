import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Panneau blanc arrondi, brique de base des sections du tableau de bord.
/// Reprend le style `.panel` de la maquette : fond blanc, bordure fine,
/// rayon 18.
class DashboardPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const DashboardPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(17),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}
