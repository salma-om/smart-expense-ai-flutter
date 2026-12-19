import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../services/chat_api_service.dart';

class ChatProvider extends ChangeNotifier {
  ChatProvider({required this.apiService});

  final ChatApiService apiService;

  final List<ChatMessage> _messages = <ChatMessage>[];
  List<ChatMessage> get messages => List<ChatMessage>.unmodifiable(_messages);

  bool isLoading = false;
  String? errorMessage;

  Future<void> sendMessage(
    String question, {
    Map<String, dynamic>? stats,
  }) async {
    final String text = question.trim();
    if (text.isEmpty || isLoading) return;

    _messages.add(ChatMessage(text: text, isUser: true));
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final Map<String, dynamic> result =
          await apiService.sendQuestion(text, stats: stats);
      _messages.add(
        ChatMessage(
          text: result['answer']?.toString() ?? 'Réponse indisponible.',
          isUser: false,
        ),
      );
    } catch (error) {
      errorMessage =
          'Impossible de joindre l’assistant. Vérifie que le backend est lancé.';
      debugPrint('ChatProvider: $error');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
