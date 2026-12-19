import 'package:flutter/material.dart';

import '../../models/chat_message.dart';
import '../../services/chatbot_service.dart';
import '../../theme/app_theme.dart';

/// Bulle de message : utilisateur à droite (bleu), assistant à gauche
/// (blanc) avec l'étiquette « simulation locale ».
class ChatBubble extends StatelessWidget {
  final ChatMessage message;

  const ChatBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final bool user = message.isUser;
    final String time =
        '${message.time.hour.toString().padLeft(2, '0')}:'
        '${message.time.minute.toString().padLeft(2, '0')}';

    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.8,
        ),
        child: Column(
          crossAxisAlignment: user
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              decoration: BoxDecoration(
                color: user ? AppColors.blue : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(user ? 16 : 4),
                  bottomRight: Radius.circular(user ? 4 : 16),
                ),
                border: user ? null : Border.all(color: AppColors.line),
              ),
              child: Text(
                message.text,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: user ? Colors.white : AppColors.ink,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              user ? time : '$time · $kSimulationLabel',
              style: const TextStyle(fontSize: 9.5, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
