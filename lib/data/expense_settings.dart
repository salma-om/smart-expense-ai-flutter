import 'dart:collection';

import '../models/category_rule.dart';
import 'categories.dart';
import 'category_rules.dart' as dictionary;

/// Réglages partagés pendant la session de démonstration.
class ExpenseSettings {
  ExpenseSettings() {
    for (final rule in _rules) {
      _supplement.remove(dictionary.normalizeText(rule.keyword));
    }
  }

  final _rules = <CategoryRule>[
    const CategoryRule(keyword: 'taxi', category: 'Transport'),
    const CategoryRule(keyword: 'bus', category: 'Transport'),
    const CategoryRule(keyword: 'train', category: 'Transport'),
    const CategoryRule(keyword: 'restaurant', category: 'Alimentation'),
    const CategoryRule(keyword: 'café', category: 'Alimentation'),
    const CategoryRule(keyword: 'courses', category: 'Alimentation'),
    const CategoryRule(keyword: 'épicerie', category: 'Alimentation'),
    const CategoryRule(keyword: 'pizza', category: 'Alimentation'),
    const CategoryRule(keyword: 'livre', category: 'Études'),
    const CategoryRule(keyword: 'cahier', category: 'Études'),
    const CategoryRule(keyword: 'impression', category: 'Études'),
    const CategoryRule(keyword: 'photocopie', category: 'Études'),
    const CategoryRule(keyword: 'cinéma', category: 'Loisirs & sorties'),
    const CategoryRule(keyword: 'sport', category: 'Loisirs & sorties'),
    const CategoryRule(keyword: 'pharmacie', category: 'Santé'),
    const CategoryRule(keyword: 'médecin', category: 'Santé'),
    const CategoryRule(keyword: 'loyer', category: 'Logement & charges'),
    const CategoryRule(keyword: 'internet', category: 'Téléphone & Internet'),
  ];

  // Les mots-clés devenus modifiables quittent le dictionnaire de secours
  // pour éviter de les réactiver après une suppression ou un renommage.
  final _supplement = {
    for (final rule in dictionary.categoryRules)
      dictionary.normalizeText(rule.keyword): rule,
  };

  late final List<CategoryRule> rules = UnmodifiableListView(_rules);

  static double? parseBudget(String input) {
    final text = input.trim();
    if (!RegExp(r'^[0-9]+([.,][0-9]{1,2})?$').hasMatch(text)) return null;
    final amount = double.tryParse(text.replaceAll(',', '.'));
    if (amount == null || amount <= 0 || amount > 10000000) return null;
    return amount;
  }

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

  String? suggestCategory(String description) => dictionary.suggestCategory(
    description,
    rules: _rules.followedBy(_supplement.values),
  );
}
