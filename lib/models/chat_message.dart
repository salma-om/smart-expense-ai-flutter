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

  const ChatMessage({
    required this.text,
    required this.isUser,
    required this.time,
    this.suggestions = const <String>[],
  });
}
