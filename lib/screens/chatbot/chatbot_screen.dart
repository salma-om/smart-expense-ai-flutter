import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/chat_message.dart';
import '../../providers/chat_provider.dart';
import '../../providers/expense_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/brand_logo.dart';

/// Assistant conversationnel branché sur le backend RAG (documents).
class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController controller = TextEditingController();

  /// Questions proposées dès l'ouverture de l'assistant.
  static const List<String> _suggestions = <String>[
    'Où en est mon budget ce mois-ci ?',
    'Répartis mon budget par catégorie',
    'Comment économiser sur mes courses ?',
    'Combien mettre de côté chaque mois ?',
  ];

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  /// Envoie la question avec les agrégats du mois choisi dans le dashboard.
  void _send() {
    final String question = controller.text.trim();
    if (question.isEmpty) return;
    _sendText(question);
  }

  /// Envoie directement une question (champ de saisie ou suggestion).
  void _sendText(String question) {
    final ExpenseProvider expenses = context.read<ExpenseProvider>();
    context.read<ChatProvider>().sendMessage(
          question,
          stats: expenses.chatStatsFor(expenses.selectedMonth),
        );
    controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppTopBar(trailing: _backButton()),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: <Widget>[
                Expanded(child: _messages()),
                _composer(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Bouton retour, comme sur la page du formulaire.
  Widget _backButton() {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: const Key('chat-back'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).maybePop(),
        child: Container(
          width: 38,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.line),
          ),
          child: const Icon(
            Icons.arrow_back_rounded,
            size: 18,
            color: AppColors.ink,
          ),
        ),
      ),
    );
  }

  Widget _messages() {
    return Consumer<ChatProvider>(
      builder: (BuildContext context, ChatProvider chat, Widget? child) {
        if (chat.messages.isEmpty && !chat.isLoading) {
          return _emptyState();
        }

        // Liste inversée : le dernier message reste collé au champ.
        // Une bulle « réfléchit… » est affichée pendant l'attente.
        final bool typing = chat.isLoading;
        final List<ChatMessage> messages = chat.messages.reversed.toList();
        return ListView.builder(
          reverse: true,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          itemCount: messages.length + (typing ? 1 : 0),
          itemBuilder: (BuildContext context, int index) {
            if (typing && index == 0) return const _TypingBubble();
            return _bubble(messages[index - (typing ? 1 : 0)]);
          },
        );
      },
    );
  }

  /// Écran d'accueil de l'assistant : logo, explication et suggestions.
  Widget _emptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const BrandLogo(size: 84, showShadow: true),
            const SizedBox(height: 16),
            const Text(
              'Assistant SmartExpense',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Pose une question sur la gestion de ton budget : '
              'courses, transport, épargne, dépassement.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Seuls les totaux du mois affiché sont envoyés à '
              'l’assistant, jamais le détail de tes dépenses.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.5,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: <Widget>[
                for (final String question in _suggestions)
                  ActionChip(
                    label: Text(
                      question,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.blue,
                      ),
                    ),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    onPressed: () => _sendText(question),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Une bulle de la conversation (utilisateur à droite, assistant à gauche).
  Widget _bubble(ChatMessage message) {
    final bool isUser = message.isUser;
    if (isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10, left: 40),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          constraints: const BoxConstraints(maxWidth: 430),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[Color(0xFF4A72EC), AppColors.blue],
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(4),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.blue.withAlpha(36),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            message.text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: Colors.white,
            ),
          ),
        ),
      );
    }

    // Bulle de l'assistant : avatar logo + carte blanche.
    return Align(
      alignment: Alignment.centerLeft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(right: 8, bottom: 2),
            child: BrandLogo(size: 26),
          ),
          Flexible(
            child: Container(
              margin: const EdgeInsets.only(bottom: 10, right: 40),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
                border: Border.all(color: AppColors.line),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.ink.withAlpha(10),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                message.text,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _composer() {
    return Consumer<ChatProvider>(
      builder: (BuildContext context, ChatProvider chat, Widget? child) {
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.line)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.ink.withAlpha(6),
                blurRadius: 12,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (chat.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    chat.errorMessage!,
                    style: const TextStyle(fontSize: 11, color: AppColors.red),
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      key: const Key('chat-input'),
                      controller: controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.ink,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Pose ta question…',
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                        filled: true,
                        fillColor: AppColors.paper,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: const BorderSide(color: AppColors.line),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: const BorderSide(color: AppColors.line),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: IconButton.filled(
                      key: const Key('chat-send'),
                      onPressed: chat.isLoading ? null : _send,
                      icon: const Icon(Icons.arrow_upward_rounded, size: 20),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.blue,
                        disabledBackgroundColor: AppColors.blueSoft,
                        disabledForegroundColor: AppColors.muted,
                        shape: const CircleBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Bulle « l'assistant réfléchit… » : pastilles animées à côté du logo.
class _TypingBubble extends StatefulWidget {
  const _TypingBubble();

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(right: 8, bottom: 2),
            child: BrandLogo(size: 26),
          ),
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: <Widget>[
                AnimatedBuilder(
                  animation: _controller,
                  builder: (BuildContext context, Widget? child) {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        for (int i = 0; i < 3; i++) ...<Widget>[
                          if (i > 0) const SizedBox(width: 4),
                          // Chaque point s'allume à son tour sur la boucle.
                          Opacity(
                            opacity:
                                0.25 + 0.75 * _pulse((i * 0.18) % 1.0).abs(),
                            child: Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: AppColors.blue,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(width: 8),
                const Text(
                  'L’assistant réfléchit…',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 0 quand le point est « éteint », ~1 quand il est au maximum.
  double _pulse(double phase) {
    final double t = (_controller.value - phase) % 1.0;
    return (1.0 - (t - 0.25).abs() * 4).clamp(0.0, 1.0);
  }
}
