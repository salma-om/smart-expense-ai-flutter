import 'package:flutter_test/flutter_test.dart';

import 'package:smartexpense_dashboard/data/categories.dart';
import 'package:smartexpense_dashboard/data/chatbot_rules.dart';

/// Nettoyage du texte et cohérence du dictionnaire du chatbot.
void main() {
  group('cleanText', () {
    test('minuscules, accents, ponctuation, apostrophes', () {
      expect(cleanText('Combien j\'ai DÉPENSÉ ?!'), 'combien j ai depense');
      expect(cleanText('  Où   va mon argent...  '), 'ou va mon argent');
      expect(cleanText('Aide-moi, stp'), 'aide moi stp');
      expect(cleanText('j’ai un budget'), 'j ai un budget');
    });

    test('pluriel simple : transports = transport', () {
      expect(cleanText('transports'), cleanText('transport'));
      expect(cleanText('Dépenses'), 'depense');
      expect(cleanText('jeux'), 'jeu');
      expect(cleanText('mois'), 'mois'); // exception
      expect(cleanText('bus'), 'bus'); // mot court
    });

    test('émojis et ponctuation seule -> texte vide', () {
      expect(cleanText('??? 🙂 !!!'), '');
      expect(cleanText(''), '');
    });

    test('arabe : lettres gardées, voyelles et formes unifiées', () {
      expect(cleanText('إِنفاق'), cleanText('انفاق'));
      expect(cleanText('ميزانية'), 'ميزانيه');
      expect(cleanText('كم صرفت؟'), 'كم صرفت');
    });
  });

  test('containsKeyword : mots entiers seulement', () {
    final String msg = cleanText('Il me reste combien sur mon budget ?');
    expect(containsKeyword(msg, cleanText('il me reste')), isTrue);
    expect(containsKeyword(msg, cleanText('reste')), isTrue);
    expect(containsKeyword(msg, cleanText('rest')), isFalse);
    expect(containsKeyword(msg, ''), isFalse);
  });

  test('chaque synonyme pointe vers une vraie catégorie', () {
    for (final ChatLanguageRules lang in kChatLanguages) {
      for (final String category in lang.categorySynonyms.values) {
        expect(kCategories, contains(category), reason: category);
      }
    }
  });

  test('chaque intention (sauf inconnu) a des mots-clés et une priorité', () {
    for (final ChatIntent intent in ChatIntent.values) {
      if (intent == ChatIntent.inconnu) continue;
      expect(kIntentPriority, contains(intent));
      expect(kFrenchRules.intentKeywords[intent], isNotEmpty);
    }
    expect(kChatExamples.length, 3);
  });
}
