import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// En-tête de section : titre à gauche, texte secondaire et/ou action à droite.
/// Reprend le style `.section` de la maquette.
class SectionHeader extends StatelessWidget {
  final String title;

  /// Petit texte à droite (par exemple le mois concerné).
  final String? trailing;

  /// Action optionnelle (bouton « Tout voir », « Détails »...).
  final Widget? action;

  final EdgeInsetsGeometry padding;

  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.action,
    this.padding = const EdgeInsets.only(top: 26, bottom: 12),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: AppColors.ink,
              ),
            ),
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: const TextStyle(fontSize: 10, color: AppColors.muted),
            ),
          if (action != null) ...<Widget>[
            const SizedBox(width: 4),
            action!,
          ],
        ],
      ),
    );
  }
}
