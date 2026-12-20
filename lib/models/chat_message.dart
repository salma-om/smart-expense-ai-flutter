import '../services/budget_planner_service.dart';

/// Origine d'une réponse de l'assistant.
enum ChatSource {
  /// Règles locales (aucune IA) : « simulation locale ».
  local,

  /// Backend RAG avec Gemini : « réponse générée par IA ».
  gemini,
}

/// Un message affiché dans l'assistant.
///
/// Modèle commun aux deux versions fusionnées : `ChatMessage(text:, isUser:)`
/// reste valide ; les autres champs sont optionnels.
class ChatMessage {
  /// Texte de la bulle.
  final String text;

  /// true = message de l'utilisateur (bulle à droite).
  final bool isUser;

  /// Heure d'envoi (maintenant par défaut).
  final DateTime time;

  /// Exemples cliquables affichés sous la bulle (aide, question inconnue).
  final List<String> suggestions;

  /// Proposition de répartition affichée en carte (planification), ou null.
  final BudgetPlan? plan;

  /// Qui a produit la réponse (ignoré pour un message de l'utilisateur).
  final ChatSource source;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? time,
    this.suggestions = const <String>[],
    this.plan,
    this.source = ChatSource.local,
  }) : time = time ?? DateTime.now();
}
