import 'dart:collection';

import '../models/category_rule.dart';
import 'categories.dart';
import 'category_rules.dart' as dictionary;

/// Règles de catégorisation modifiables pendant la session du compte.
class ExpenseSettings {
  ExpenseSettings() {
    for (final rule in _rules) {
      _supplement.remove(dictionary.normalizeText(rule.keyword));
    }
  }

  // Règles fournies par défaut avec l'application.
  static const List<CategoryRule> defaultRules = <CategoryRule>[
    CategoryRule(keyword: 'taxi', category: 'Transport'),
    CategoryRule(keyword: 'bus', category: 'Transport'),
    CategoryRule(keyword: 'train', category: 'Transport'),
    CategoryRule(keyword: 'restaurant', category: 'Alimentation'),
    CategoryRule(keyword: 'café', category: 'Alimentation'),
    CategoryRule(keyword: 'courses', category: 'Alimentation'),
    CategoryRule(keyword: 'épicerie', category: 'Alimentation'),
    CategoryRule(keyword: 'pizza', category: 'Alimentation'),
    CategoryRule(keyword: 'livre', category: 'Études'),
    CategoryRule(keyword: 'cahier', category: 'Études'),
    CategoryRule(keyword: 'impression', category: 'Études'),
    CategoryRule(keyword: 'photocopie', category: 'Études'),
    CategoryRule(keyword: 'cinéma', category: 'Loisirs & sorties'),
    CategoryRule(keyword: 'sport', category: 'Loisirs & sorties'),
    CategoryRule(keyword: 'pharmacie', category: 'Santé'),
    CategoryRule(keyword: 'médecin', category: 'Santé'),
    CategoryRule(keyword: 'loyer', category: 'Logement & charges'),
    CategoryRule(keyword: 'internet', category: 'Téléphone & Internet'),
  ];

  final _rules = <CategoryRule>[...defaultRules];

  // Les mots-clés devenus modifiables quittent le dictionnaire de secours
  // pour éviter de les réactiver après une suppression ou un renommage.
  final _supplement = {
    for (final rule in dictionary.categoryRules)
      dictionary.normalizeText(rule.keyword): rule,
  };

  late final List<CategoryRule> rules = UnmodifiableListView(_rules);

  String? validateRule(String keyword, {int? index}) {
    final text = keyword.trim();
    final key = dictionary.normalizeText(text);
    if (text.length > 60 || !RegExp('[a-z0-9]').hasMatch(key)) {
      return 'Saisis un mot-clé contenant une lettre ou un chiffre (60 caractères maximum).';
    }
    for (var i = 0; i < _rules.length; i++) {
      if (i != index && dictionary.normalizeText(_rules[i].keyword) == key) {
        return 'Ce mot-clé existe déjà. Modifie la règle existante.';
      }
    }
    return null;
  }

  void saveRule(String keyword, String category, {int? index}) {
    final error = validateRule(keyword, index: index);
    if (error != null) throw ArgumentError(error);
    if (!kCategories.contains(category)) {
      throw ArgumentError('Catégorie invalide.');
    }
    final rule = CategoryRule(keyword: keyword.trim(), category: category);
    if (index == null) {
      _rules.add(rule);
    } else {
      _rules[index] = rule;
    }
    _supplement.remove(dictionary.normalizeText(rule.keyword));
  }

  void deleteRule(int index) => _rules.removeAt(index);

  /// Seulement les règles visibles et modifiables par l'utilisateur
  /// (page Paramètres). Elles priment sur l'IA : c'est un choix explicite.
  ///
  /// Les règles par défaut (« taxi », « sport »…) ne comptent pas : l'IA les
  /// connaît déjà et décide mieux qu'elles. Seules les règles AJOUTÉES ou
  /// MODIFIÉES par l'utilisateur passent avant l'IA.
  String? suggestFromUserRules(String description) => dictionary.suggestCategory(
        description,
        rules: _rules.where(
          (CategoryRule r) => !defaultRules.any(
            (CategoryRule d) =>
                d.keyword == r.keyword && d.category == r.category,
          ),
        ),
      );

  String? suggestCategory(String description) => dictionary.suggestCategory(
    description,
    rules: _rules.followedBy(_supplement.values),
  );
}
