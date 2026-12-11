import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Grille de quatre tuiles de synthèse, deux par ligne.
class SummaryCard extends StatelessWidget {
  final List<StatTile> tiles;

  const SummaryCard({super.key, required this.tiles});

  @override
  Widget build(BuildContext context) {
    final List<Widget> rows = <Widget>[];

    for (int i = 0; i < tiles.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: 12));
      final StatTile? right = i + 1 < tiles.length ? tiles[i + 1] : null;

      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: _Tile(data: tiles[i])),
            const SizedBox(width: 12),
            Expanded(
              child: right != null ? _Tile(data: right) : const SizedBox(),
            ),
          ],
        ),
      );
    }

    return Column(children: rows);
  }
}

/// Contenu d'une tuile : icône, intitulé, valeur et suffixe.
class StatTile {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String? suffix; // « MAD », « ce mois »…

  const StatTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    this.suffix,
  });
}

/// Une tuile : icône + intitulé, puis valeur en gras.
class _Tile extends StatelessWidget {
  final StatTile data;

  const _Tile({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(data.icon, size: 15, color: data.color),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  data.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: <Widget>[
                Text(
                  data.value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    color: AppColors.ink,
                  ),
                ),
                if (data.suffix != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 3),
                    child: Text(
                      data.suffix!,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
