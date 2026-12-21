import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/chat_provider.dart';
import '../theme/app_theme.dart';

/// Paramètres : activer l'assistant en ligne (backend RAG + Gemini).
/// Désactivé par défaut et à chaque démarrage : l'envoi de données hors du
/// téléphone est toujours un choix explicite.
class AssistantSettingsPanel extends StatelessWidget {
  const AssistantSettingsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    // Absent (tests, écrans isolés) : rien n'est affiché.
    final ChatProvider? chat = context.watch<ChatProvider?>();
    if (chat == null) return const SizedBox.shrink();

    // Material (et non un simple fond) : l'interrupteur y dessine son effet.
    return Padding(
      key: const Key('assistant-settings-panel'),
      padding: const EdgeInsets.only(top: 18),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.line),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SwitchListTile(
                key: const Key('assistant-online-switch'),
                value: chat.onlineEnabled,
                onChanged: chat.setOnlineEnabled,
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Assistant en ligne (Gemini)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const Text(
                'Pour les conseils seulement. Ta question et les totaux du mois '
                '(jamais le détail des dépenses) sont envoyés au serveur de '
                'l’application, puis à Google Gemini. Les chiffres restent '
                'calculés sur le téléphone. Nécessite le backend lancé (README). '
                'Désactivé à chaque démarrage.',
                style: TextStyle(
                  fontSize: 11,
                  height: 1.5,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
