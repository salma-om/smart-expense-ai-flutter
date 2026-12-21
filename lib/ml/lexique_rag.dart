import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../data/category_rules.dart' show normalizeText;

/// Partie « recherche » du RAG : retrouve, dans le lexique embarqué
/// (assets/ml/lexique_categories.json), les entrées proches d'une description.
///
/// Les indices trouvés sont ajoutés au message envoyé au LLM. Ils l'aident
/// surtout sur la darija, les marques marocaines et les mots ambigus.
class LexiqueRag {
  LexiqueRag._();
  static final LexiqueRag instance = LexiqueRag._();

  static const String assetPath = 'assets/ml/lexique_categories.json';

  final List<_Term> _terms = <_Term>[];
  final Set<String> _vague = <String>{};
  final Set<String> _suggerables = <String>{};
  final List<_Confusion> _confusions = <_Confusion>[];
  Future<void>? _loading;

  Future<void> ensureLoaded() => _loading ??= _load();

  Future<void> _load() async {
    final Map<String, dynamic> data =
        jsonDecode(await rootBundle.loadString(assetPath))
            as Map<String, dynamic>;
    for (final dynamic v in data['descriptions_insuffisantes'] as List) {
      _vague.add(_norm(v as String));
    }
    for (final dynamic raw in data['categories'] as List) {
      final Map<String, dynamic> c = raw as Map<String, dynamic>;
      final String name = c['nom'] as String;
      if (c['statut'] == 'suggerable') _suggerables.add(name);
      for (final String key in const <String>['fr', 'darija', 'en', 'marques_lieux']) {
        for (final dynamic t in c[key] as List) {
          final String n = _norm(t as String);
          if (n.length >= 2) _terms.add(_Term(n, name));
        }
      }
      for (final dynamic raw2 in c['ne_pas_confondre'] as List) {
        final Map<String, dynamic> m = raw2 as Map<String, dynamic>;
        _confusions.add(_Confusion(
          _norm(m['terme'] as String),
          m['plutot'] as String,
          m['raison'] as String,
        ));
      }
    }
  }

  static String _norm(String s) =>
      normalizeText(s).replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ').trim();

  static bool _hasWord(String text, String term) {
    int from = 0;
    while (true) {
      final int i = text.indexOf(term, from);
      if (i < 0) return false;
      final bool okLeft = i == 0 || text[i - 1] == ' ';
      final int end = i + term.length;
      final bool okRight = end == text.length || text[end] == ' ';
      if (okLeft && okRight) return true;
      from = i + 1;
    }
  }

  /// Vrai si la description est trop vague (« paiement », « achat »…).
  bool isVague(String description) => _vague.contains(_norm(description));

  /// Vrai si [category] fait partie des catégories que l'IA peut proposer.
  bool isSuggerable(String category) => _suggerables.contains(category);

  /// Recherche les catégories du lexique qui correspondent à la description.
  LexiqueMatch search(String description) {
    final String text = _norm(description);
    final Map<String, List<String>> byCategory = <String, List<String>>{};
    final Map<String, int> score = <String, int>{};
    if (text.isEmpty) return LexiqueMatch.empty;

    for (final _Term t in _terms) {
      if (!text.contains(t.text) || !_hasWord(text, t.text)) continue;
      final List<String> list = byCategory.putIfAbsent(t.category, () => <String>[]);
      if (!list.contains(t.text)) list.add(t.text);
      // Un terme long (« croquettes pour chat ») pèse plus qu'un mot court.
      score[t.category] = (score[t.category] ?? 0) + t.text.length;
    }
    final List<String> ranked = score.keys.toList()
      ..sort((String a, String b) => score[b]!.compareTo(score[a]!));

    final Set<String> words = text.split(' ').where((String w) => w.length > 3).toSet();
    final List<_Confusion> notes = _confusions
        .where((_Confusion c) => c.term.split(' ').any(words.contains))
        .take(3)
        .toList();

    return LexiqueMatch(
      ranked: ranked.take(3).toList(),
      termsByCategory: byCategory,
      notes: notes.map((_Confusion c) => '« ${c.term} » → ${c.target} (${c.reason})').toList(),
    );
  }
}

class LexiqueMatch {
  const LexiqueMatch({
    required this.ranked,
    required this.termsByCategory,
    required this.notes,
  });

  static const LexiqueMatch empty = LexiqueMatch(
    ranked: <String>[],
    termsByCategory: <String, List<String>>{},
    notes: <String>[],
  );

  /// Catégories du lexique, de la plus probable à la moins probable (max 3).
  final List<String> ranked;
  final Map<String, List<String>> termsByCategory;
  final List<String> notes;

  bool get isEmpty => ranked.isEmpty;

  /// Indices lisibles ajoutés au message du LLM.
  String toPromptHints() {
    if (ranked.isEmpty && notes.isEmpty) return 'Aucun indice dans le lexique.';
    final StringBuffer b = StringBuffer();
    for (final String c in ranked) {
      final List<String> terms = termsByCategory[c]!.take(4).toList();
      b.writeln('- mots reconnus ${terms.map((String t) => '« $t »').join(', ')} → $c');
    }
    for (final String n in notes) {
      b.writeln('- attention : $n');
    }
    return b.toString().trim();
  }
}

class _Term {
  const _Term(this.text, this.category);
  final String text;
  final String category;
}

class _Confusion {
  const _Confusion(this.term, this.target, this.reason);
  final String term;
  final String target;
  final String reason;
}
