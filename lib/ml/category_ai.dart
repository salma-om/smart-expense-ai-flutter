import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:llamadart/llamadart.dart';
import 'package:path_provider/path_provider.dart';

import '../data/category_rules.dart' show normalizeText;
import 'category_suggestion.dart';
import 'lexique_rag.dart';

/// Catégorisation des dépenses par un LLM pré-entraîné exécuté SUR LE TÉLÉPHONE
/// (llama.cpp via llamadart), aidé par le lexique (RAG). Aucun accès réseau.
///
/// Le modèle (.gguf) n'est pas dans l'APK : il est copié une fois par câble USB
/// dans  Android/data/com.example.smart_expense_ai/files/models/
/// Sans modèle, l'application utilise le lexique puis les mots-clés.
class CategoryAi {
  CategoryAi._();
  static final CategoryAi instance = CategoryAi._();

  static const String unknownLabel = 'Catégorie inconnue';

  LlamaEngine? _engine;
  Future<bool>? _loading;
  String? modelName;

  /// Les requêtes passent l'une après l'autre (un seul modèle en mémoire).
  Future<void> _queue = Future<void>.value();
  int _latest = 0;

  bool get isReady => _engine != null;

  /// Vrai pendant le chargement du modèle en mémoire (20 à 30 s).
  bool get isLoading => _loading != null && _engine == null && !_loadFailed;
  bool _loadFailed = false;
  List<String>? _primedFor;

  /// Charge le modèle si un fichier .gguf est présent. Sans risque à rappeler.
  Future<bool> warmUp() => _loading ??= _load();

  Future<bool> _load() async {
    try {
      await LexiqueRag.instance.ensureLoaded();
      final File? file = await _findModel();
      if (file == null) {
        debugPrint('CategoryAi : aucun modèle .gguf trouvé, mode lexique.');
        _loadFailed = true;
        return false;
      }
      _engine = await LlamaEngine.load(
        LlamaModel(ModelSource.path(file.path)),
        // Les prompts de catégorisation sont courts : 2048 jetons suffisent.
        params: const ModelParams(
          contextSize: 2048,
          // 4 fils = les 4 gros cœurs du téléphone ; les petits cœurs
          // ralentissent le calcul au lieu de l'accélérer.
          numberOfThreads: 4,
          numberOfThreadsBatch: 4,
        ),
      );
      modelName = file.uri.pathSegments.last;
      debugPrint('CategoryAi : modèle chargé ($modelName).');
      return true;
    } catch (error) {
      debugPrint('CategoryAi : chargement impossible : $error');
      _engine = null;
      _loadFailed = true;
      return false;
    }
  }

  /// Cherche le premier .gguf dans les dossiers « models » de l'application.
  static Future<File?> _findModel() async {
    final List<Directory> roots = <Directory>[];
    if (Platform.isAndroid) {
      final Directory? ext = await getExternalStorageDirectory();
      if (ext != null) roots.add(ext);
    }
    roots.add(await getApplicationDocumentsDirectory());
    for (final Directory root in roots) {
      final Directory dir = Directory('${root.path}/models');
      try {
        if (!await dir.exists()) {
          debugPrint('CategoryAi : dossier absent ${dir.path}');
          continue;
        }
        final List<File> ggufs = await dir
            .list()
            .where((FileSystemEntity e) =>
                e is File && e.path.toLowerCase().endsWith('.gguf'))
            .cast<File>()
            .toList();
        ggufs.sort((File a, File b) => a.path.compareTo(b.path));
        debugPrint('CategoryAi : ${dir.path} -> ${ggufs.length} fichier(s) .gguf');
        for (final File f in ggufs) {
          if (await f.length() > 0) return f;
        }
      } catch (error) {
        debugPrint('CategoryAi : lecture impossible de ${dir.path} : $error');
      }
    }
    return null;
  }

  /// Lance une génération et attend la VRAIE fin du calcul. En cas de délai
  /// dépassé, le calcul est annulé avant de rendre la main : sinon le moteur
  /// reste occupé et refuse les demandes suivantes (« already in progress »).
  Future<String> _generate(
    List<LlamaChatMessage> messages, {
    required int maxTokens,
    Duration? timeout,
  }) async {
    final LlamaEngine engine = _engine!;
    final Future<String> result = engine
        .create(
          messages,
          // Pas de « réflexion » : réponse directe, plus rapide.
          enableThinking: false,
          responseFormat: responseSchema,
          params: GenerationParams(maxTokens: maxTokens, temp: 0),
        )
        .text();
    if (timeout == null) return result;
    try {
      return await result.timeout(timeout);
    } on TimeoutException {
      engine.cancelGeneration();
      try {
        await result;
      } catch (_) {}
      rethrow;
    }
  }

  /// Fait lire les consignes au modèle à l'avance (une seule fois) : il les
  /// garde en mémoire, et les vraies suggestions sont ensuite bien plus rapides.
  Future<void> prime(List<String> categories) async {
    if (!await warmUp()) return;
    if (_primedFor != null && listEquals(_primedFor, categories)) return;
    _primedFor = List<String>.of(categories);
    final Stopwatch watch = Stopwatch()..start();
    _queue = _queue.then((_) async {
      try {
        await _generate(
          <LlamaChatMessage>[
            LlamaChatMessage.fromText(
              role: LlamaChatRole.system,
              text: buildSystemPrompt(categories),
            ),
            LlamaChatMessage.fromText(
              role: LlamaChatRole.user,
              text: buildUserPrompt('café', LexiqueMatch.empty),
            ),
          ],
          maxTokens: 16,
        );
        debugPrint('CategoryAi : consignes préchargées en ${watch.elapsedMilliseconds} ms');
      } catch (error) {
        debugPrint('CategoryAi : préchargement impossible : $error');
      }
    });
    await _queue;
  }

  /// Suggère une catégorie pour [description], parmi [categories] (celles de
  /// l'utilisateur) ou une nouvelle. [rulesFallback] = ancienne suggestion.
  Future<CategorySuggestion> suggest(
    String description,
    List<String> categories, {
    String? Function(String)? rulesFallback,
  }) {
    final Completer<CategorySuggestion> done = Completer<CategorySuggestion>();
    final int ticket = ++_latest;
    _queue = _queue.then((_) async {
      // Une saisie plus récente attend derrière : inutile de faire calculer
      // le modèle pour une description déjà dépassée.
      if (ticket != _latest) {
        done.complete(_fallback(description, categories, rulesFallback));
        return;
      }
      try {
        done.complete(await _suggest(description, categories, rulesFallback));
      } catch (error) {
        debugPrint('CategoryAi : erreur ou délai dépassé : $error');
        done.complete(_fallback(description, categories, rulesFallback));
      }
    });
    return done.future;
  }

  Future<CategorySuggestion> _suggest(
    String description,
    List<String> categories,
    String? Function(String)? rulesFallback,
  ) async {
    final LexiqueRag rag = LexiqueRag.instance;
    await rag.ensureLoaded();
    final String text = description.trim();
    if (text.length < 2 || rag.isVague(text)) {
      return const CategorySuggestion(
        kind: SuggestionKind.unknown,
        source: SuggestionSource.lexicon,
      );
    }
    await warmUp();
    final LlamaEngine? engine = _engine;
    if (engine == null) return _fallback(text, categories, rulesFallback);

    final LexiqueMatch match = rag.search(text);
    final Stopwatch watch = Stopwatch()..start();
    final String raw = await _generate(
      <LlamaChatMessage>[
        LlamaChatMessage.fromText(
          role: LlamaChatRole.system,
          text: buildSystemPrompt(categories),
        ),
        LlamaChatMessage.fromText(
          role: LlamaChatRole.user,
          text: buildUserPrompt(text, match),
        ),
      ],
      maxTokens: 40,
      timeout: const Duration(seconds: 90),
    );
    debugPrint('CategoryAi : "$text" -> $raw (${watch.elapsedMilliseconds} ms)');
    return interpret(raw, categories, SuggestionSource.llm);
  }

  /// Sans modèle : meilleure catégorie du lexique, sinon les mots-clés.
  CategorySuggestion _fallback(
    String description,
    List<String> categories,
    String? Function(String)? rulesFallback,
  ) {
    final LexiqueRag rag = LexiqueRag.instance;
    final LexiqueMatch match = rag.search(description);
    if (!match.isEmpty) {
      final String best = match.ranked.first;
      final String? owned = matchExisting(best, categories);
      if (owned != null) {
        return CategorySuggestion(
          kind: SuggestionKind.existing,
          source: SuggestionSource.lexicon,
          category: owned,
        );
      }
      return CategorySuggestion(
        kind: SuggestionKind.newCategory,
        source: SuggestionSource.lexicon,
        category: best,
      );
    }
    final String? rule = rulesFallback?.call(description);
    if (rule != null) {
      return CategorySuggestion(
        kind: SuggestionKind.existing,
        source: SuggestionSource.rules,
        category: rule,
      );
    }
    return CategorySuggestion.unknownRules;
  }

  // ---------------------------------------------------------------------------
  // Prompt (identique à tools/ia/evaluer_modele.py pour que les tests sur PC
  // mesurent exactement ce que fait l'application).
  // ---------------------------------------------------------------------------

  static String buildSystemPrompt(List<String> categories) => '''
Classe une dépense d'étudiant au Maroc. Description en français, en darija en lettres latines (3 = ع, 7 = ح, 9 = ق) ou en anglais ; fautes possibles.

Catégories de l'utilisateur :
${categories.map((String c) => '- $c').join('\n')}

Règles :
1. Si une catégorie de la liste convient, recopie son nom exact ("nouvelle": false).
2. Sinon, propose une catégorie courte et générale en français, ex. "Animaux", "Sport & fitness" ("nouvelle": true). Jamais "Autres" si le domaine est clair.
3. Description trop vague ("paiement", "achat") : "$unknownLabel".
4. Objet offert à quelqu'un : cadeaux. Produit pour un animal : Animaux.

Exemples :
"tacos avec des amis" -> {"categorie": "Alimentation", "nouvelle": false}
"croquettes pour mon chat" -> {"categorie": "Animaux", "nouvelle": true}
"parfum offert à ma sœur" -> {"categorie": "Cadeaux & solidarité", "nouvelle": false}

Réponds uniquement en JSON.''';

  static String buildUserPrompt(String description, LexiqueMatch match) => '''
Description : "$description"
Indices du lexique :
${match.toPromptHints()}''';

  static const Map<String, dynamic> responseSchema = <String, dynamic>{
    'type': 'json_schema',
    'json_schema': <String, dynamic>{
      'name': 'categorie_depense',
      'schema': <String, dynamic>{
        'type': 'object',
        'properties': <String, dynamic>{
          'categorie': <String, dynamic>{'type': 'string', 'maxLength': 40},
          'nouvelle': <String, dynamic>{'type': 'boolean'},
        },
        'required': <String>['categorie', 'nouvelle'],
        'additionalProperties': false,
      },
    },
  };

  // ---------------------------------------------------------------------------
  // Lecture et contrôle de la réponse du modèle
  // ---------------------------------------------------------------------------

  static String _key(String s) {
    String k = normalizeText(s).replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (k.endsWith('s') && k.length > 4) k = k.substring(0, k.length - 1);
    return k;
  }

  /// Retrouve une catégorie existante au nom identique ou très proche
  /// (accents, pluriel, « & » / « et »). Évite les doublons.
  static String? matchExisting(String name, List<String> categories) {
    final String key = _key(name.replaceAll(' et ', ' & '));
    if (key.isEmpty) return null;
    for (final String c in categories) {
      if (_key(c.replaceAll(' et ', ' & ')) == key) return c;
    }
    return null;
  }

  @visibleForTesting
  static CategorySuggestion interpret(
    String raw,
    List<String> categories,
    SuggestionSource source,
  ) {
    String name = '';
    try {
      final int start = raw.indexOf('{');
      final int end = raw.lastIndexOf('}');
      final Map<String, dynamic> json =
          jsonDecode(raw.substring(start, end + 1)) as Map<String, dynamic>;
      name = (json['categorie'] as String? ?? '').trim();
    } catch (_) {
      name = raw.replaceAll(RegExp(r'["{}]'), '').trim();
    }
    name = name.replaceAll(RegExp(r'\s+'), ' ');

    if (name.isEmpty || _key(name) == _key(unknownLabel) || _key(name) == 'inconnue') {
      return CategorySuggestion(kind: SuggestionKind.unknown, source: source);
    }
    final String? owned = matchExisting(name, categories);
    if (owned != null) {
      return CategorySuggestion(
        kind: SuggestionKind.existing,
        source: source,
        category: owned,
      );
    }
    if (name.length > 40) name = name.substring(0, 40).trim();
    name = name[0].toUpperCase() + name.substring(1);
    return CategorySuggestion(
      kind: SuggestionKind.newCategory,
      source: source,
      category: name,
    );
  }

  Future<void> dispose() async {
    await _engine?.dispose();
    _engine = null;
    _loading = null;
  }
}
