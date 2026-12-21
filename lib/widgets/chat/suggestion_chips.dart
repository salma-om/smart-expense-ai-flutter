import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Exemples de questions cliquables : toucher un exemple l'envoie.
class SuggestionChips extends StatelessWidget {
  final List<String> suggestions;
  final ValueChanged<String> onSelected;

  const SuggestionChips({
    super.key,
    required this.suggestions,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        for (final String s in suggestions)
          ActionChip(
            key: ValueKey<String>('suggestion-$s'),
            label: Text(s),
            onPressed: () => onSelected(s),
            labelStyle: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.blue,
            ),
            backgroundColor: AppColors.blueSoft,
            side: BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            visualDensity: VisualDensity.compact,
          ),
      ],
    );
  }
}
