/// Résultat d'une suggestion de catégorie.
enum SuggestionKind {
  /// Une catégorie que l'utilisateur possède déjà.
  existing,

  /// Une catégorie qui n'existe pas encore : à créer après confirmation.
  newCategory,

  /// Description trop vague pour décider.
  unknown,
}

/// D'où vient la suggestion (affiché à l'utilisateur, par honnêteté).
enum SuggestionSource {
  /// Modèle de langage local (Qwen / Gemma) aidé par le lexique (RAG).
  llm,

  /// Recherche dans le lexique, utilisée quand le modèle n'est pas installé.
  lexicon,

  /// Règles par mots-clés historiques de l'application.
  rules,
}

class CategorySuggestion {
  const CategorySuggestion({
    required this.kind,
    required this.source,
    this.category,
  });

  final SuggestionKind kind;
  final SuggestionSource source;

  /// Nom de la catégorie (null si [kind] == unknown).
  final String? category;

  static const CategorySuggestion unknownRules = CategorySuggestion(
    kind: SuggestionKind.unknown,
    source: SuggestionSource.rules,
  );

  String get sourceLabel => switch (source) {
        SuggestionSource.llm => 'IA locale',
        SuggestionSource.lexicon => 'Lexique (modèle IA non installé)',
        SuggestionSource.rules => 'Règle par mot-clé',
      };
}
