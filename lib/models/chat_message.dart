import '../services/budget_planner_service.dart';

/// Un message affiché dans l'onglet Assistant.
class ChatMessage {
  /// Texte de la bulle.
  final String text;

  /// true = message de l'utilisateur (bulle à droite).
  final bool isUser;

  /// Heure d'envoi.
  final DateTime time;

  /// Exemples cliquables affichés sous la bulle (aide, question inconnue).
  final List<String> suggestions;

  /// Proposition de répartition affichée en carte (planification), ou null.
  final BudgetPlan? plan;

  const ChatMessage({
    required this.text,
    required this.isUser,
    required this.time,
    this.suggestions = const <String>[],
    this.plan,
  });
}
