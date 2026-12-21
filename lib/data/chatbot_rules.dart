/// Dictionnaire du chatbot local : mots-clés des intentions, mots de
/// période, synonymes de catégories et exemples cliquables.
///
/// Ce fichier contient des DONNÉES, pas de logique de réponse. Pour ajouter
/// une langue (arabe, darija), on crée un nouvel objet [ChatLanguageRules]
/// et on l'ajoute à [kChatLanguages] : le service n'a pas à changer.
///
/// Les mots-clés sont écrits SANS accents. Ils passent par [cleanText],
/// comme le message de l'utilisateur : les deux sont donc toujours
/// comparés sous la même forme (minuscules, sans accents, sans pluriel).
library;

import 'category_rules.dart' show normalizeText;

/// Intentions reconnues par le chatbot.
enum ChatIntent {
  totalCategorie,
  budgetRestant,
  categorieDominante,
  comparaison,
  planifierBudget,

  /// Demande de conseil (économiser, épargner…) : traitée par l'assistant
  /// en ligne (RAG + Gemini) s'il est activé, sinon message local.
  conseil,
  aide,
  inconnu,
}

/// Ordre de priorité en cas d'égalité de score : une demande précise
/// passe avant une demande générale.
const List<ChatIntent> kIntentPriority = <ChatIntent>[
  ChatIntent.planifierBudget,
  ChatIntent.budgetRestant,
  ChatIntent.comparaison,
  ChatIntent.categorieDominante,
  // Avant le total : « comment économiser sur mes courses ? » est un
  // conseil, pas le total de la catégorie Alimentation.
  ChatIntent.conseil,
  ChatIntent.totalCategorie,
  ChatIntent.aide,
];

/// Règles d'une langue.
class ChatLanguageRules {
  final String code;
  final Map<ChatIntent, List<String>> intentKeywords;
  final List<String> currentMonthWords;
  final List<String> previousMonthWords;

  /// Nom du mois -> numéro (1 = janvier).
  final Map<String, int> monthNames;

  /// Synonyme -> catégorie de l'application (valeur de kCategories).
  final Map<String, String> categorySynonyms;

  final List<String> confirmWords;
  final List<String> cancelWords;

  const ChatLanguageRules({
    required this.code,
    required this.intentKeywords,
    required this.currentMonthWords,
    required this.previousMonthWords,
    required this.monthNames,
    required this.categorySynonyms,
    required this.confirmWords,
    required this.cancelWords,
  });
}

/// Français (v1).
const ChatLanguageRules kFrenchRules = ChatLanguageRules(
  code: 'fr',
  intentKeywords: <ChatIntent, List<String>>{
    ChatIntent.totalCategorie: <String>[
      'combien', 'total', 'depense', 'depenser', 'somme', 'montant',
      'coute', 'paye', 'payer', 'achat',
    ],
    ChatIntent.budgetRestant: <String>[
      'reste', 'restant', 'rester', 'il me reste', 'disponible', 'encore',
      'solde', 'depasse', 'depassement', 'budget', 'limite',
    ],
    ChatIntent.categorieDominante: <String>[
      'le plus', 'plus gros', 'plus grosse', 'plus cher', 'plus chere',
      'dominante', 'principale', 'top', 'ou va mon argent', 'maximum',
    ],
    // Pas de mots de période ici (« mois dernier ») : ils servent seulement
    // à choisir le mois. Sinon « mes dépenses du mois dernier » serait pris
    // pour une comparaison.
    ChatIntent.comparaison: <String>[
      'comparer', 'comparaison', 'compare', 'par rapport', 'evolution',
      'augmente', 'augmentation', 'baisse', 'diminue', 'difference',
      'hausse',
    ],
    ChatIntent.planifierBudget: <String>[
      'planifier', 'plan', 'repartir', 'repartition', 'organiser',
      'j ai un budget', 'budget de', 'propose',
    ],
    ChatIntent.conseil: <String>[
      'conseil', 'astuce', 'economiser', 'economie', 'epargner', 'epargne',
      'mettre de cote', 'depenser moins', 'reduire', 'comment gerer',
    ],
    ChatIntent.aide: <String>[
      'aide', 'aider', 'help', 'que peux tu faire', 'exemple', 'bonjour',
      'salut', 'salam', 'coucou',
    ],
  },
  currentMonthWords: <String>[
    'ce mois', 'ce mois ci', 'mois en cours', 'mois actuel', 'du mois',
  ],
  previousMonthWords: <String>[
    'mois dernier', 'mois precedent', 'mois passe', 'le mois d avant',
  ],
  monthNames: <String, int>{
    'janvier': 1, 'fevrier': 2, 'mars': 3, 'avril': 4, 'mai': 5, 'juin': 6,
    'juillet': 7, 'aout': 8, 'septembre': 9, 'octobre': 10, 'novembre': 11,
    'decembre': 12,
  },
  categorySynonyms: <String, String>{
    'nourriture': 'Alimentation',
    'manger': 'Alimentation',
    'bouffe': 'Alimentation',
    'repas': 'Alimentation',
    'alimentaire': 'Alimentation',
    'courses': 'Alimentation',
    'deplacement': 'Transport',
    'trajet': 'Transport',
    'etude': 'Études',
    'ecole': 'Études',
    'fac': 'Études',
    'universite': 'Études',
    'fourniture': 'Études',
    'loisir': 'Loisirs & sorties',
    'sortie': 'Loisirs & sorties',
    'divertissement': 'Loisirs & sorties',
    'maison': 'Logement & charges',
    'appartement': 'Logement & charges',
    'facture': 'Logement & charges',
    'medical': 'Santé',
    'vetement': 'Vêtements',
    'habit': 'Vêtements',
    'abonnement': 'Abonnements numériques',
    'cadeau': 'Cadeaux & solidarité',
  },
  confirmWords: <String>[
    'oui', 'valider', 'valide', 'confirmer', 'confirme', 'ok', 'd accord',
    'appliquer', 'applique',
  ],
  cancelWords: <String>['non', 'annuler', 'annule', 'stop', 'refuser'],
);

/// Langues actives. Pour ajouter la darija : `kDarijaRules` ici.
const List<ChatLanguageRules> kChatLanguages = <ChatLanguageRules>[
  kFrenchRules,
];

/// Les 3 exemples cliquables (messages d'aide et « inconnu »).
const List<String> kChatExamples = <String>[
  'Combien j\'ai dépensé en transport ce mois ?',
  'Combien il me reste sur mon budget ?',
  'J\'ai un budget de 2000 MAD, aide-moi à le répartir',
];

/// Mots des noms de catégories qui ne doivent pas suffire à reconnaître
/// une catégorie (trop courants : « non », « autre », « frais »…).
const Set<String> kCategoryNameStopWords = <String>{
  'non', 'classee', 'autre', 'frai', 'et',
};

/// Mots qui gardent leur « s » / « x » final (« mois » ≠ « moi »).
const Set<String> kPluralExceptions = <String>{'mois', 'plus'};

// ---------------------------------------------------------------------------
// Nettoyage du texte
// ---------------------------------------------------------------------------

/// Nettoie un texte pour la comparaison :
/// minuscules, sans accents, ponctuation -> espace, pluriel simple retiré.
/// Les lettres arabes sont conservées (extension future).
///
/// « Combien j'ai dépensé en Transports ? » -> « combien j ai depense en transport »
String cleanText(String text) {
  final String lowered = _normalizeArabic(
    normalizeText(text).replaceAll('œ', 'oe').replaceAll('æ', 'ae'),
  );
  final String spaced = lowered.replaceAll(
    RegExp(r'[^a-z0-9ء-ي٠-٩]+'),
    ' ',
  );
  return spaced
      .trim()
      .split(' ')
      .where((String w) => w.isNotEmpty)
      .map(singularize)
      .join(' ');
}

/// Pluriel simple : un mot de plus de 3 lettres perd son « s » ou « x »
/// final (« transports » -> « transport »), sauf exceptions.
String singularize(String word) {
  if (word.length <= 3 || kPluralExceptions.contains(word)) return word;
  if (word.endsWith('s') || word.endsWith('x')) {
    return word.substring(0, word.length - 1);
  }
  return word;
}

/// Vrai si [cleanedKeyword] apparaît comme mot(s) entier(s) dans
/// [cleanedMessage]. Les deux doivent déjà être passés par [cleanText].
bool containsKeyword(String cleanedMessage, String cleanedKeyword) {
  if (cleanedKeyword.isEmpty) return false;
  return ' $cleanedMessage '.contains(' $cleanedKeyword ');
}

/// Arabe : retire les voyelles courtes et le tatweel, unifie alef,
/// ta marbuta et alef maqsura (« إِنفاق » et « انفاق » se comparent).
String _normalizeArabic(String text) => text
    .replaceAll(RegExp('[ً-ٰٟـ]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');
