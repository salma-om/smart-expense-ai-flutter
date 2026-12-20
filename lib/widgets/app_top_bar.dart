import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'brand_logo.dart';

class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({super.key, this.trailing, this.onAssistant});

  final Widget? trailing;

  /// Bouton assistant affiché seulement si ce callback est fourni.
  final VoidCallback? onAssistant;

  @override
  Size get preferredSize => const Size.fromHeight(58);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 58,
      titleSpacing: 22,
      // Le retour est déjà géré dans les pages (bouton rond dédié).
      automaticallyImplyLeading: false,
      title: Row(
        children: <Widget>[
          // Logo de l'application, commun à toutes les pages.
          const BrandLogo(size: 32),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'SmartExpense AI',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: context.colors.ink,
              ),
            ),
          ),
          // Accès au chatbot depuis toutes les pages.
          if (onAssistant != null) ...<Widget>[
            const SizedBox(width: 8),
            IconButton(
              key: const Key('assistant-button'),
              onPressed: onAssistant,
              tooltip: 'Assistant budget',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              icon: Icon(
                Icons.smart_toy_rounded,
                size: 19,
                color: context.colors.ink,
              ),
            ),
          ],
          // Action à droite (déconnexion), absente par défaut.
          if (trailing != null) ...<Widget>[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}
