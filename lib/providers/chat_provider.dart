import 'package:flutter/material.dart';

import '../data/chatbot_rules.dart';
import '../models/category_budget.dart';
import '../models/chat_message.dart';
import '../services/budget_planner_service.dart';
import '../services/chat_api_service.dart';
import '../services/chatbot_service.dart';
import 'expense_provider.dart';

/// Conversation de l'assistant : UN assistant, DEUX moteurs.
///
/// 1. Moteur LOCAL (règles, ChatbotService) : toutes les questions
///    chiffrées et la planification du budget. Chiffres exacts, hors ligne.
/// 2. Assistant EN LIGNE (backend RAG + Gemini) : seulement les questions
///    que les règles ne comprennent pas et les demandes de conseil, et
///    seulement si l'utilisateur l'a activé dans Paramètres.
/// Gemini ne calcule rien et n'enregistre rien : en cas d'erreur, la
/// réponse locale est affichée à la place.
class ChatProvider extends ChangeNotifier {
  ChatProvider({
    required this.apiService,
    this.expenses,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    expenses?.addListener(_onExpensesChanged);
    _session = expenses?.settings;
  }

  final ChatApiService apiService;

  /// Données du compte connecté (null : moteur local sans données).
  final ExpenseProvider? expenses;

  final DateTime Function() _clock;

  /// Moteur local. Il ne peut écrire QUE par [_applyPlan], appelé par sa
  /// méthode confirm() (après « Valider » ou « oui »).
  late final ChatbotService local = ChatbotService(
    applyPlan: expenses == null ? null : _applyPlan,
  );

  final List<ChatMessage> _messages = <ChatMessage>[];
  List<ChatMessage> get messages => List<ChatMessage>.unmodifiable(_messages);

  /// Vrai pendant un appel à l'assistant en ligne.
  bool isLoading = false;
  String? errorMessage;

  // ---------------------------------------------------------------------------
  // Assistant en ligne (Gemini) : désactivé par défaut
  // ---------------------------------------------------------------------------

  bool _onlineEnabled = false;

  /// Vrai si l'utilisateur a accepté d'envoyer sa question et les totaux
  /// du mois au backend (puis à Google Gemini).
  bool get onlineEnabled => _onlineEnabled;

  void setOnlineEnabled(bool value) {
    if (value == _onlineEnabled) return;
    _onlineEnabled = value;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Carte de planification
  // ---------------------------------------------------------------------------

  /// Index du message dont la carte de plan est active (en attente).
  int? pendingIndex;

  /// État des cartes inactives : index du message -> « Appliquée »…
  final Map<int, String> planStatus = <int, String>{};

  /// Case « Mettre aussi le budget du mois à … » de la carte active.
  bool replaceMonthly = false;

  /// Vrai pendant l'enregistrement d'une répartition.
  bool saving = false;

  // ---------------------------------------------------------------------------
  // Envoi d'un message
  // ---------------------------------------------------------------------------

  /// Envoie [question]. [stats] : totaux à envoyer à l'assistant en ligne ;
  /// par défaut ceux du mois compris dans la question (calculés par
  /// expense_calculator).
  Future<void> sendMessage(
    String question, {
    Map<String, dynamic>? stats,
  }) async {
    final String text = question.trim();
    if (text.isEmpty || isLoading || saving) return;
    errorMessage = null;

    // « oui » / « non » pendant qu'une proposition attend = boutons.
    final ConfirmationWord? word = local.confirmationOf(text);
    if (word != null && local.pendingPlan != null) {
      _messages.add(ChatMessage(text: text, isUser: true, time: _clock()));
      notifyListeners();
      if (word == ConfirmationWord.yes) {
        await confirmPlan();
      } else {
        cancelPlan();
      }
      return;
    }

    final BudgetPlan? previous = local.pendingPlan;
    final ChatContext context = _context();
    final ChatReply reply = local.reply(text, context);
    _messages.add(ChatMessage(text: text, isUser: true, time: _clock()));

    final bool needsOnline =
        reply.intent == ChatIntent.inconnu ||
        reply.intent == ChatIntent.conseil;
    if (!needsOnline || !_onlineEnabled) {
      if (reply.plan != null) {
        // La nouvelle proposition remplace l'ancienne (lecture seule).
        _closePlan(previous, 'Remplacée');
        replaceMonthly = false;
        pendingIndex = _messages.length;
      }
      _addLocal(reply);
      notifyListeners();
      return;
    }

    // Assistant en ligne, avec repli sur la réponse locale.
    isLoading = true;
    notifyListeners();
    try {
      final Map<String, dynamic> result = await apiService.sendQuestion(
        text,
        stats: stats ?? _statsFor(text, context),
      );
      _messages.add(
        ChatMessage(
          text: result['answer']?.toString() ?? 'Réponse indisponible.',
          isUser: false,
          time: _clock(),
          source: ChatSource.gemini,
        ),
      );
    } catch (error) {
      errorMessage =
          'Assistant en ligne indisponible (backend arrêté ou pas '
          'd’internet) : réponse locale affichée.';
      debugPrint('ChatProvider: $error');
      _addLocal(reply);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Ajuste la proposition en attente (boutons −5 % / +5 %).
  void adjustPlan(int index, int delta) {
    local.adjustPending(index, delta);
    notifyListeners();
  }

  void setReplaceMonthly(bool value) {
    replaceMonthly = value;
    notifyListeners();
  }

  /// « Valider » : seul chemin qui enregistre des réglages.
  Future<void> confirmPlan() async {
    final BudgetPlan? plan = local.pendingPlan;
    if (plan == null || saving) return;
    saving = true;
    notifyListeners();
    final ChatReply reply = await local.confirm(
      _context(),
      replaceMonthlyBudget: replaceMonthly,
    );
    saving = false;
    if (local.pendingPlan == null) _closePlan(plan, 'Appliquée');
    _addLocal(reply);
    notifyListeners();
  }

  /// « Annuler » : rien n'est enregistré.
  void cancelPlan() {
    final BudgetPlan? plan = local.pendingPlan;
    final ChatReply reply = local.cancel();
    _closePlan(plan, 'Annulée');
    _addLocal(reply);
    notifyListeners();
  }

  /// Vide la conversation (changement de compte, déconnexion).
  void clear() {
    _messages.clear();
    planStatus.clear();
    pendingIndex = null;
    replaceMonthly = false;
    saving = false;
    isLoading = false;
    errorMessage = null;
    local.cancel();
    notifyListeners();
  }

  @override
  void dispose() {
    expenses?.removeListener(_onExpensesChanged);
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Interne
  // ---------------------------------------------------------------------------

  /// Session du compte : ExpenseProvider recrée ses réglages à chaque
  /// connexion et déconnexion (clear()). Un nouvel objet = nouvelle session.
  Object? _session;

  void _onExpensesChanged() {
    final Object? session = expenses?.settings;
    if (identical(session, _session)) return;
    _session = session;
    // Le compte suivant ne doit jamais voir la conversation précédente.
    if (_messages.isNotEmpty || local.pendingPlan != null) clear();
  }

  ChatContext _context() {
    final ExpenseProvider? data = expenses;
    if (data == null) {
      return ChatContext(expenses: const [], now: _clock());
    }
    return ChatContext(
      expenses: data.allExpenses,
      budgets: data.budgets,
      categoryLimits: data.categoryBudgets,
      suggestCategory: data.settings.suggestCategory,
      now: _clock(),
    );
  }

  /// Totaux du mois compris dans la question (« en novembre »), sinon le
  /// mois en cours. Null si aucune donnée n'est disponible.
  Map<String, dynamic>? _statsFor(String text, ChatContext context) {
    final ExpenseProvider? data = expenses;
    if (data == null) return null;
    final String month = local.analyze(text, now: context.now).period.key;
    return data.chatStatsFor(month);
  }

  Future<void> _applyPlan(
    String month,
    List<CategoryBudget> limits,
    double? monthlyBudget,
  ) async {
    final ExpenseProvider data = expenses!;
    await data.saveCategoryBudgets(month, limits);
    if (monthlyBudget != null) await data.setBudget(month, monthlyBudget);
  }

  void _addLocal(ChatReply reply) {
    _messages.add(
      ChatMessage(
        text: reply.text,
        isUser: false,
        time: _clock(),
        suggestions: reply.suggestions,
        plan: reply.plan,
      ),
    );
  }

  /// Fige la carte active avec sa dernière version et son état.
  void _closePlan(BudgetPlan? last, String status) {
    final int? index = pendingIndex;
    if (index == null || index >= _messages.length) return;
    final ChatMessage m = _messages[index];
    _messages[index] = ChatMessage(
      text: m.text,
      isUser: m.isUser,
      time: m.time,
      plan: last ?? m.plan,
    );
    planStatus[index] = status;
    pendingIndex = null;
  }
}
