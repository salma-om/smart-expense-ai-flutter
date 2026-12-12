import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({super.key, this.trailing});

  /// Widget optionnel à droite de la barre (ex. bouton de déconnexion).
  /// Null en test et sur les pages qui n'en veulent pas.
  final Widget? trailing;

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
          // Logo carré bleu, comme la maquette.
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.blue,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.account_balance_wallet_rounded,
              size: 17,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 9),
          const Expanded(
            child: Text(
              'SmartExpense AI',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: AppColors.ink,
              ),
            ),
          ),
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
