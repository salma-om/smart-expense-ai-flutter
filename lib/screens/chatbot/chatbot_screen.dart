import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/chat_message.dart';
import '../../providers/chat_provider.dart';
import '../../providers/expense_provider.dart';
import '../../services/budget_planner_service.dart';
import '../../services/chatbot_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/chat/plan_card.dart';
import '../../widgets/chat/suggestion_chips.dart';

/// Mention des réponses de l'assistant en ligne.
const String kGeminiLabel =
    'Réponse générée par IA (Gemini) · conseils généraux, peut contenir '
    'des erreurs';

/// Assistant : moteur local (chiffres, budget) + assistant en ligne
/// optionnel (backend RAG + Gemini) pour les conseils. Voir ChatProvider.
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
    'Comment économiser sur mes courses ?',
    'Combien mettre de côté chaque mois ?',
    'Combien j\'ai dépensé en transport ce mois ?',
    'J\'ai un budget de 2000 MAD, aide-moi à le répartir',
  ];

  /// Longueur maximale d'une question.
  static const int maxLength = 300;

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
  /// Les totaux éventuellement envoyés en ligne sont ceux du mois compris
  /// dans la question (calculés par ChatProvider).
  void _sendText(String question) {
    context.read<ChatProvider>().sendMessage(question);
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
        final List<ChatMessage> messages = chat.messages;
        return ListView.builder(
          key: const Key('chat-list'),
          reverse: true,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          itemCount: messages.length + (typing ? 1 : 0),
          itemBuilder: (BuildContext context, int index) {
            if (typing && index == 0) return const _TypingBubble();
            // Liste inversée : on retrouve l'index réel du message.
            final int i = messages.length - 1 - (index - (typing ? 1 : 0));
            return _bubble(chat, i, messages[i]);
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
            Text(
              context.watch<ChatProvider>().onlineEnabled
                  ? 'Chiffres calculés sur ton téléphone (simulation locale). '
                        'Assistant en ligne activé : pour les conseils, ta '
                        'question et les totaux du mois sont envoyés à Gemini, '
                        'jamais le détail de tes dépenses.'
                  : 'Chiffres calculés sur ton téléphone (simulation locale). '
                        'Assistant en ligne (Gemini) désactivé : rien n’est '
                        'envoyé. Active-le dans Paramètres pour les conseils.',
              key: const Key('chat-privacy-note'),
              textAlign: TextAlign.center,
              style: const TextStyle(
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
                    key: ValueKey<String>('suggestion-$question'),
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
  /// Sous chaque réponse : sa mention (simulation locale ou IA), puis les
  /// exemples cliquables (dernier message) et la carte de budget.
  Widget _bubble(ChatProvider chat, int index, ChatMessage message) {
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
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Container(
                    margin: const EdgeInsets.only(right: 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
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
                  const SizedBox(height: 3),
                  Text(
                    message.source == ChatSource.gemini
                        ? kGeminiLabel
                        : kSimulationLabel,
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: AppColors.muted,
                    ),
                  ),
                  if (message.plan != null) ...<Widget>[
                    const SizedBox(height: 8),
                    _planCard(chat, index, message),
                  ],
                  if (message.suggestions.isNotEmpty &&
                      index == chat.messages.length - 1) ...<Widget>[
                    const SizedBox(height: 8),
                    SuggestionChips(
                      suggestions: message.suggestions,
                      onSelected: _sendText,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Carte de planification : active si c'est la proposition en attente.
  Widget _planCard(ChatProvider chat, int index, ChatMessage message) {
    final ExpenseProvider expenses = context.watch<ExpenseProvider>();
    final BudgetPlan? pending = chat.local.pendingPlan;
    final bool active = index == chat.pendingIndex && pending != null;
    final BudgetPlan plan = active ? pending : message.plan!;
    return PlanCard(
      plan: plan,
      active: active,
      status: chat.planStatus[index],
      currentMonthlyBudget: expenses.hasBudget(plan.month)
          ? expenses.budgetFor(plan.month)
          : null,
      existingLimits: expenses.categoryBudgetsFor(plan.month).length,
      replaceMonthly: chat.replaceMonthly,
      onReplaceMonthlyChanged: chat.setReplaceMonthly,
      onAdjust: chat.adjustPlan,
      onConfirm: chat.confirmPlan,
      onCancel: chat.cancelPlan,
      busy: chat.saving,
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
                      maxLength: maxLength,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.ink,
                      ),
                      decoration: InputDecoration(
                        counterText: '',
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
                      onPressed: chat.isLoading || chat.saving ? null : _send,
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
