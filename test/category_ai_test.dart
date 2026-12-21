import 'package:flutter_test/flutter_test.dart';
import 'package:smartexpense_dashboard/data/categories.dart';
import 'package:smartexpense_dashboard/ml/category_ai.dart';
import 'package:smartexpense_dashboard/ml/category_suggestion.dart';

void main() {
  CategorySuggestion read(String raw) =>
      CategoryAi.interpret(raw, kCategories, SuggestionSource.llm);

  test('catégorie existante recopiée exactement', () {
    final CategorySuggestion s =
        read('{"categorie": "Alimentation", "nouvelle": false}');
    expect(s.kind, SuggestionKind.existing);
    expect(s.category, 'Alimentation');
  });

  test('nom proche (accents, casse, « et ») ramené à la catégorie existante', () {
    expect(read('{"categorie": "sante", "nouvelle": true}').category, 'Santé');
    expect(read('{"categorie": "Loisirs et sorties", "nouvelle": false}').category,
        'Loisirs & sorties');
  });

  test('nouvelle catégorie proposée', () {
    final CategorySuggestion s =
        read('{"categorie": "animaux", "nouvelle": true}');
    expect(s.kind, SuggestionKind.newCategory);
    expect(s.category, 'Animaux');
  });

  test('catégorie inconnue', () {
    expect(read('{"categorie": "Catégorie inconnue", "nouvelle": false}').kind,
        SuggestionKind.unknown);
  });

  test('réponse mal formée sans planter', () {
    expect(read('Transport').category, 'Transport');
  });
}
