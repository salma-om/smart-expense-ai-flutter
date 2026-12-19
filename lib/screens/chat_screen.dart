import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/chatbot_rules.dart';
import '../models/chat_message.dart';
import '../providers/expense_provider.dart';
import '../services/chatbot_service.dart';
import '../theme/app_theme.dart';
import '../widgets/chat/chat_bubble.dart';
import '../widgets/chat/suggestion_chips.dart';

/// Onglet « Assistant » : chatbot LOCAL (règles, aucun modèle d'IA).
/// Il lit les données du compte connecté dans ExpenseProvider.
/// L'historique vit seulement ici : il disparaît à la déconnexion.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, this.clock});

  /// Horloge injectable pour les tests (par défaut : DateTime.now).
  final DateTime Function()? clock;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  /// Longueur maximale d'un message.
  static const int maxLength = 300;

  final ChatbotService _bot = ChatbotService();
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  late final List<ChatMessage> _messages = <ChatMessage>[
    ChatMessage(
      text:
          'Bonjour ! Je réponds à des questions simples sur tes dépenses, '
          'avec des règles locales. Essaie par exemple :',
      isUser: false,
      time: _now(),
      suggestions: kChatExamples,
    ),
  ];

  DateTime _now() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    // Le bouton d'envoi suit le contenu du champ.
    _input.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  ChatContext _context() {
    final ExpenseProvider provider = context.read<ExpenseProvider>();
    return ChatContext(
      expenses: provider.allExpenses,
      budgets: provider.budgets,
      suggestCategory: provider.settings.suggestCategory,
      now: _now(),
    );
  }

  void _send(String raw) {
    final String text = raw.trim();
    if (text.isEmpty) return;
    final ChatReply reply = _bot.reply(text, _context());
    setState(() {
      _messages
        ..add(ChatMessage(text: text, isUser: true, time: _now()))
        ..add(
          ChatMessage(
            text: reply.text,
            isUser: false,
            time: _now(),
            suggestions: reply.suggestions,
          ),
        );
      _input.clear();
    });
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool canSend = _input.text.trim().isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Padding(
                  padding: EdgeInsets.fromLTRB(22, 12, 22, 0),
                  child: Text(
                    'Assistant',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(22, 8, 22, 6),
                  child: _LocalBanner(),
                ),
                Expanded(
                  child: ListView.separated(
                    key: const Key('chat-list'),
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
                    itemCount: _messages.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (BuildContext context, int i) {
                      final ChatMessage m = _messages[i];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          ChatBubble(message: m),
                          // Exemples cliquables : seulement sous le dernier
                          // message, pour ne pas encombrer l'historique.
                          if (m.suggestions.isNotEmpty &&
                              i == _messages.length - 1) ...<Widget>[
                            const SizedBox(height: 8),
                            SuggestionChips(
                              suggestions: m.suggestions,
                              onSelected: _send,
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
                _InputBar(
                  controller: _input,
                  canSend: canSend,
                  maxLength: maxLength,
                  onSend: () => _send(_input.text),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bandeau permanent : rappelle que tout est calculé localement.
class _LocalBanner extends StatelessWidget {
  const _LocalBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('chat-local-banner'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.blueSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        children: <Widget>[
          Icon(Icons.offline_bolt_rounded, size: 16, color: AppColors.blue),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Assistant local : simulation locale par règles, aucune IA '
              'réelle, aucune donnée envoyée.',
              style: TextStyle(
                fontSize: 11,
                height: 1.4,
                color: AppColors.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Champ de saisie + bouton d'envoi (désactivé si le champ est vide).
class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool canSend;
  final int maxLength;
  final VoidCallback onSend;

  const _InputBar({
    required this.controller,
    required this.canSend,
    required this.maxLength,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              key: const Key('chat-input'),
              controller: controller,
              maxLength: maxLength,
              minLines: 1,
              maxLines: 3,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: const InputDecoration(
                hintText: 'Pose une question sur tes dépenses…',
                counterText: '',
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton.filled(
            key: const Key('chat-send'),
            onPressed: canSend ? onSend : null,
            tooltip: 'Envoyer',
            icon: const Icon(Icons.send_rounded, size: 19),
          ),
        ],
      ),
    );
  }
}
