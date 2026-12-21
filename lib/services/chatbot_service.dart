/// Chatbot LOCAL de SmartExpense : des règles, aucun modèle d'IA.
///
/// Pipeline d'un message :
///   1. nettoyer   (cleanText : minuscules, sans accents ni ponctuation)
///   2. intention  (l'intention qui a le plus de mots-clés trouvés gagne)
///   3. entités    (catégorie, période, montant)
///   4. calcul     (expense_calculator = mêmes calculs que Statistiques)
///   5. phrase     (modèle de réponse rempli avec les chiffres)
///
/// Aucun widget ici : le service se teste sans écran ni base de données.
library;

import '../data/categories.dart';
import '../data/chatbot_rules.dart';
import '../models/category_budget.dart';
import '../models/category_total.dart';
import '../models/expense.dart';
import '../models/stats_models.dart';
import '../utils/dashboard_helpers.dart';
import '../utils/stats_format.dart';
import 'budget_planner_service.dart';
import 'expense_calculator.dart';
import 'stats_calculator.dart' show kUnclassifiedCategory;

/// Étiquette affichée sur chaque réponse du chatbot.
const String kSimulationLabel = 'simulation locale';

/// Étiquette de la proposition de répartition.
const String kIllustrativeLabel = 'résultat illustratif';

/// Enregistre une répartition confirmée : les limites du mois, et le
/// budget mensuel si [monthlyBudget] n'est pas null.
typedef ApplyPlan =
    Future<void> Function(
      String month,
      List<CategoryBudget> limits,
      double? monthlyBudget,
    );

/// Réponse courte « oui » / « non » à une proposition.
enum ConfirmationWord { yes, no }

/// Données lues par le chatbot (instantané du compte connecté).
class ChatContext {
  /// Dépenses de l'utilisateur connecté.
  final List<Expense> expenses;

  /// Budgets mensuels : clé « aaaa-MM » -> montant. Absent = pas de budget.
  final Map<String, double> budgets;

  /// Limites par catégorie : clé « aaaa-MM » -> (catégorie -> limite).
  final Map<String, Map<String, double>> categoryLimits;

  /// Catégorisation par mots-clés de l'application (règles de la session
  /// et dictionnaire CategoryRule), ou null.
  final String? Function(String text)? suggestCategory;

  /// « Maintenant » : passé en paramètre pour des tests reproductibles.
  final DateTime now;

  const ChatContext({
    required this.expenses,
    required this.now,
    this.budgets = const <String, double>{},
    this.categoryLimits = const <String, Map<String, double>>{},
    this.suggestCategory,
  });
}

/// Résultat de l'analyse d'un message (étapes 1 à 3).
class ChatAnalysis {
  final String cleaned;
  final ChatIntent intent;
  final Map<ChatIntent, int> scores;
  final List<String> categories;
  final StatsPeriod period;

  /// Vrai si l'utilisateur a cité une période (sinon : mois courant).
  final bool hasExplicitPeriod;

  /// Numéro du mois cité par son nom (« janvier » -> 1), sinon null.
  final int? namedMonth;

  /// Année écrite après le nom du mois (« janvier 2027 »), sinon null.
  final int? namedYear;

  /// Vrai si la période vient de « mois dernier / mois précédent ».
  final bool saidPreviousMonth;

  final List<double> amounts;

  const ChatAnalysis({
    required this.cleaned,
    required this.intent,
    required this.scores,
    required this.categories,
    required this.period,
    required this.hasExplicitPeriod,
    required this.namedMonth,
    required this.saidPreviousMonth,
    required this.amounts,
    this.namedYear,
  });
}

/// Réponse du chatbot.
class ChatReply {
  final String text;
  final ChatIntent intent;
  final List<String> suggestions;

  /// Proposition de répartition à afficher en carte, ou null.
  final BudgetPlan? plan;

  const ChatReply({
    required this.text,
    required this.intent,
    this.suggestions = const <String>[],
    this.plan,
  });
}

class ChatbotService {
  ChatbotService({
    List<ChatLanguageRules> languages = kChatLanguages,
    this.planner = const BudgetPlannerService(),
    this.applyPlan,
  }) : _intentKeywords = _cleanIntentKeywords(languages),
       _confirmWords = _cleanAll(languages.expand((l) => l.confirmWords)),
       _cancelWords = _cleanAll(languages.expand((l) => l.cancelWords)),
      _currentWords = _cleanAll(languages.expand((l) => l.currentMonthWords)),
      _previousWords = _cleanAll(languages.expand((l) => l.previousMonthWords)),
      _monthNames = <String, int>{
        for (final ChatLanguageRules l in languages)
          for (final MapEntry<String, int> e in l.monthNames.entries)
            cleanText(e.key): e.value,
      },
      _categoryTerms = _buildCategoryTerms(languages);

  /// Nombre maximal de catégories traitées dans un message.
  static const int maxCategories = 3;

  /// Calcule les propositions (fonction B).
  final BudgetPlannerService planner;

  /// SEULE fonction qui écrit des réglages : appelée par [confirm], jamais
  /// ailleurs. Null = rien ne peut être enregistré.
  final ApplyPlan? applyPlan;

  BudgetPlan? _pendingPlan;

  /// Proposition qui attend « Valider » ou « Annuler », ou null.
  BudgetPlan? get pendingPlan => _pendingPlan;

  final Map<ChatIntent, List<String>> _intentKeywords;
  final List<String> _confirmWords;
  final List<String> _cancelWords;
  final List<String> _currentWords;
  final List<String> _previousWords;
  final Map<String, int> _monthNames;

  /// Terme nettoyé -> catégorie (noms des catégories et synonymes).
  final Map<String, String> _categoryTerms;

  // -------------------------------------------------------------------------
  // Analyse (étapes 1 à 3)
  // -------------------------------------------------------------------------

  ChatAnalysis analyze(
    String message, {
    required DateTime now,
    String? Function(String text)? suggestCategory,
  }) {
    // 1. Nettoyer.
    final String cleaned = cleanText(message);

    // 3. Entités (calculées avant le score : elles donnent des bonus).
    final List<String> categories = _findCategories(
      cleaned,
      message,
      suggestCategory,
    );
    final _PeriodMatch period = _findPeriod(cleaned, now);
    final List<double> amounts = extractAmounts(message)
      ..removeWhere((double a) => a == period.year);

    // 2. Intention : nombre de mots-clés trouvés + bonus d'entités.
    final Map<ChatIntent, int> scores = <ChatIntent, int>{
      for (final MapEntry<ChatIntent, List<String>> e
          in _intentKeywords.entries)
        e.key: e.value.where((String k) => containsKeyword(cleaned, k)).length,
    };
    if (categories.isNotEmpty) {
      scores[ChatIntent.totalCategorie] =
          (scores[ChatIntent.totalCategorie] ?? 0) + 1;
    }
    if (amounts.isNotEmpty) {
      scores[ChatIntent.planifierBudget] =
          (scores[ChatIntent.planifierBudget] ?? 0) + 1;
    }

    ChatIntent intent = ChatIntent.inconnu;
    int best = 0;
    for (final ChatIntent candidate in kIntentPriority) {
      final int score = scores[candidate] ?? 0;
      if (score > best) {
        best = score;
        intent = candidate;
      }
    }

    return ChatAnalysis(
      cleaned: cleaned,
      intent: intent,
      scores: scores,
      categories: categories,
      period: period.period,
      hasExplicitPeriod: period.explicit,
      namedMonth: period.namedMonth,
      saidPreviousMonth: period.previousWords,
      namedYear: period.year,
      amounts: amounts,
    );
  }

  // -------------------------------------------------------------------------
  // Réponse (étapes 4 et 5)
  // -------------------------------------------------------------------------

  /// Réponse à un message. Ne modifie JAMAIS les réglages : au plus, une
  /// nouvelle proposition est mise en attente de confirmation.
  ChatReply reply(String message, ChatContext ctx) {
    if (confirmationOf(message) != null) {
      return ChatReply(
        intent: ChatIntent.planifierBudget,
        text: _pendingPlan == null
            ? 'Il n\'y a rien à confirmer pour le moment.'
            : 'Utilise les boutons « Valider » ou « Annuler » de la carte.',
      );
    }
    final ChatAnalysis a = analyze(
      message,
      now: ctx.now,
      suggestCategory: ctx.suggestCategory,
    );
    return switch (a.intent) {
      ChatIntent.totalCategorie => _total(a, ctx),
      ChatIntent.budgetRestant => _budget(a, ctx),
      ChatIntent.categorieDominante => _dominant(a, ctx),
      ChatIntent.comparaison => _comparison(a, ctx),
      ChatIntent.planifierBudget => _plan(a, ctx),
      ChatIntent.conseil => adviceOfflineReply(),
      ChatIntent.aide => helpReply(),
      ChatIntent.inconnu => unknownReply(),
    };
  }

  // -------------------------------------------------------------------------
  // Planification (fonction B) : proposer, ajuster, confirmer, annuler
  // -------------------------------------------------------------------------

  /// « oui », « valider », « ok »… -> yes ; « non », « annuler »… -> no.
  /// Seulement pour un message court (4 mots au plus) et sans ambiguïté.
  ConfirmationWord? confirmationOf(String message) {
    final String cleaned = cleanText(message);
    if (cleaned.isEmpty || cleaned.split(' ').length > 4) return null;
    final bool yes = _confirmWords.any((w) => containsKeyword(cleaned, w));
    final bool no = _cancelWords.any((w) => containsKeyword(cleaned, w));
    if (yes == no) return null;
    return yes ? ConfirmationWord.yes : ConfirmationWord.no;
  }

  ChatReply _plan(ChatAnalysis a, ChatContext ctx) {
    if (a.amounts.isEmpty) {
      return const ChatReply(
        intent: ChatIntent.planifierBudget,
        text:
            'Quel budget veux-tu répartir ? Écris par exemple « j\'ai un '
            'budget de 2000 MAD ».',
      );
    }
    if (a.amounts.length > 1) {
      return const ChatReply(
        intent: ChatIntent.planifierBudget,
        text: 'Donne un seul montant, s\'il te plaît (par exemple 2000 MAD).',
      );
    }
    final String month = _planMonth(a, ctx.now).key;
    final PlanResult result = planner.propose(a.amounts.single, month: month);
    if (!result.isOk) {
      return ChatReply(intent: ChatIntent.planifierBudget, text: result.error!);
    }
    // Une nouvelle proposition remplace l'ancienne (rien n'est enregistré).
    _pendingPlan = result.plan;
    return ChatReply(
      intent: ChatIntent.planifierBudget,
      plan: result.plan,
      text:
          'Voici une proposition de répartition de '
          '${_mad(result.plan!.totalMad)} pour ${_monthText(StatsPeriod.fromKey(month))}. '
          'Ajuste les parts si besoin, puis valide. Rien n\'est enregistré '
          'sans ton accord.',
    );
  }

  /// Mois de la répartition : le mois cité (sa PROCHAINE occurrence),
  /// sinon le mois en cours.
  StatsPeriod _planMonth(ChatAnalysis a, DateTime now) {
    final int? named = a.namedMonth;
    if (named == null) return StatsPeriod.of(now);
    if (a.namedYear != null) return a.period; // année écrite
    return StatsPeriod(named >= now.month ? now.year : now.year + 1, named);
  }

  /// Ajuste la proposition en attente (boutons −5 % / +5 %).
  BudgetPlan? adjustPending(int index, int delta) {
    final BudgetPlan? plan = _pendingPlan;
    if (plan == null) return null;
    return _pendingPlan = planner.adjust(plan, index, delta);
  }

  /// Annule la proposition : rien n'est enregistré.
  ChatReply cancel() {
    final bool had = _pendingPlan != null;
    _pendingPlan = null;
    return ChatReply(
      intent: ChatIntent.planifierBudget,
      text: had
          ? 'Répartition annulée, aucun réglage modifié.'
          : 'Il n\'y a rien à annuler pour le moment.',
    );
  }

  /// Applique la proposition en attente. C'est le SEUL endroit qui appelle
  /// [applyPlan]. Le budget mensuel est fixé s'il n'existe pas encore, ou
  /// remplacé seulement si [replaceMonthlyBudget] est vrai (case cochée).
  Future<ChatReply> confirm(
    ChatContext ctx, {
    bool replaceMonthlyBudget = false,
  }) async {
    final BudgetPlan? plan = _pendingPlan;
    if (plan == null) {
      return const ChatReply(
        intent: ChatIntent.planifierBudget,
        text: 'Il n\'y a rien à confirmer pour le moment.',
      );
    }
    if (!plan.isValid) {
      return ChatReply(
        intent: ChatIntent.planifierBudget,
        text:
            'La répartition doit totaliser 100 % (actuellement '
            '${plan.totalPercent} %). Ajuste les parts avant de valider.',
      );
    }
    final ApplyPlan? apply = applyPlan;
    if (apply == null) {
      return const ChatReply(
        intent: ChatIntent.planifierBudget,
        text: 'Enregistrement indisponible : aucun réglage modifié.',
      );
    }

    final List<CategoryBudget> limits = planner.toCategoryBudgets(plan);
    final double? current = ctx.budgets[plan.month];
    final bool setMonthly =
        current == null ||
        (replaceMonthlyBudget && (current * 100).round() != (plan.totalMad * 100).round());
    try {
      await apply(plan.month, limits, setMonthly ? plan.totalMad : null);
    } catch (_) {
      return const ChatReply(
        intent: ChatIntent.planifierBudget,
        text:
            'Enregistrement impossible pour le moment. La proposition reste '
            'en attente : réessaie.',
      );
    }
    _pendingPlan = null;

    final String month = _monthText(StatsPeriod.fromKey(plan.month));
    final StringBuffer text = StringBuffer(
      'Répartition appliquée pour $month : ${limits.length} '
      '${limits.length == 1 ? 'limite enregistrée' : 'limites enregistrées'}.',
    );
    if (setMonthly) {
      text.write(' Budget du mois fixé à ${_mad(plan.totalMad)}.');
    }
    text.write(' Les alertes par catégorie apparaissent sur l\'accueil et '
        'dans Statistiques.');
    return ChatReply(intent: ChatIntent.planifierBudget, text: text.toString());
  }

  /// Message d'aide + 3 exemples cliquables.
  ChatReply helpReply() => const ChatReply(
    intent: ChatIntent.aide,
    suggestions: kChatExamples,
    text:
        'Je suis un assistant local (sans IA réelle). Je peux te donner le '
        'total d\'une catégorie, ton budget restant, ta catégorie principale, '
        'comparer deux mois, ou t\'aider à répartir un budget.',
  );

  /// Conseil demandé sans assistant en ligne : les conseils rédigés
  /// viennent du RAG (Gemini), le moteur local ne fait que des calculs.
  ChatReply adviceOfflineReply() => const ChatReply(
    intent: ChatIntent.conseil,
    suggestions: kChatExamples,
    text:
        'Les conseils rédigés viennent de l\'assistant en ligne (Gemini), '
        'désactivé ou indisponible pour le moment (Paramètres). Je peux en '
        'revanche calculer tes dépenses ou répartir un budget :',
  );

  /// Réponse de secours : jamais d'erreur, toujours des exemples.
  ChatReply unknownReply() => const ChatReply(
    intent: ChatIntent.inconnu,
    suggestions: kChatExamples,
    text: 'Je n\'ai pas compris ta question. Essaie par exemple :',
  );

  ChatReply _total(ChatAnalysis a, ChatContext ctx) {
    final String month = _monthText(a.period);
    if (a.categories.isEmpty) {
      final double total = monthTotal(ctx.expenses, a.period);
      final int count = expenseCountOf(ctx.expenses, a.period);
      final String text = count == 0
          ? 'Aucune dépense enregistrée en $month.'
          : 'En $month, tu as dépensé ${_mad(total)} au total '
                '(${_count(count)}).\nPour une catégorie précise, cite-la '
                '(par exemple « transport »).';
      return ChatReply(text: text, intent: ChatIntent.totalCategorie);
    }

    if (a.categories.length == 1) {
      final String category = a.categories.single;
      final CategoryTotal? total = categoryTotalOf(
        ctx.expenses,
        a.period,
        category,
      );
      final String text = total == null
          ? 'Aucune dépense en $category en $month.'
          : 'En $month, tu as dépensé ${_mad(total.amountMad)} en $category '
                '(${_count(_countIn(ctx, a.period, category))}, '
                '${total.percentText} du total du mois).';
      return ChatReply(text: text, intent: ChatIntent.totalCategorie);
    }

    final StringBuffer text = StringBuffer('En $month :');
    for (final String category in a.categories) {
      final CategoryTotal? total = categoryTotalOf(
        ctx.expenses,
        a.period,
        category,
      );
      text.write('\n• $category : ');
      text.write(
        total == null
            ? 'aucune dépense'
            : '${_mad(total.amountMad)} '
                  '(${_count(_countIn(ctx, a.period, category))})',
      );
    }
    return ChatReply(text: text.toString(), intent: ChatIntent.totalCategorie);
  }

  ChatReply _budget(ChatAnalysis a, ChatContext ctx) {
    final String monthKey = a.period.key;
    final String month = _monthText(a.period);
    final Map<String, double> limits =
        ctx.categoryLimits[monthKey] ?? const <String, double>{};
    final List<String> lines = <String>[];

    // Une catégorie citée : réponse sur sa limite.
    for (final String category in a.categories) {
      final double? limit = limits[category];
      if (limit == null) {
        final double spent =
            categoryTotalOf(ctx.expenses, a.period, category)?.amountMad ?? 0;
        lines.add(
          'Aucune limite définie pour $category en $month '
          '(${_mad(spent)} dépensés).',
        );
        continue;
      }
      final CategoryLimitStatus s = categoryLimitStatus(
        ctx.expenses,
        a.period,
        category,
        limit,
      );
      lines.add(
        s.isOver
            ? '⚠ $category : limite de ${_mad(limit)} dépassée de '
                  '${_mad(-s.remainingMad)} (${_mad(s.spentMad)} dépensés).'
            : '$category : ${_mad(s.spentMad)} dépensés sur une limite de '
                  '${_mad(limit)}. Il te reste ${_mad(s.remainingMad)}.',
      );
    }
    if (a.categories.isNotEmpty) {
      return ChatReply(
        text: lines.join('\n'),
        intent: ChatIntent.budgetRestant,
      );
    }

    // Budget mensuel global.
    final double? budget = ctx.budgets[monthKey];
    if (budget == null) {
      lines.add(
        'Aucun budget n\'est défini pour $month. Définis-en un dans '
        'Paramètres, ou écris par exemple « j\'ai un budget de 2000 MAD ».',
      );
    } else {
      final BudgetSnapshot s = budgetSnapshot(ctx.expenses, a.period, budget);
      if (s.isOver) {
        lines.add(
          '⚠ Budget de $month dépassé de ${_mad(-s.remaining)} '
          '(${_mad(s.spent)} dépensés pour ${_mad(budget)} prévus).',
        );
      } else {
        final int daysLeft = _daysLeft(a.period, ctx.now);
        final String perDay = daysLeft > 0 && s.remaining > 0
            ? ', soit environ ${_mad(s.remaining / daysLeft)} par jour '
                  'pendant ${daysLeft == 1 ? 'le dernier jour' : 'les $daysLeft jours restants'}'
            : '';
        lines.add(
          'Budget de $month : ${_mad(budget)}. Dépensé : ${_mad(s.spent)}. '
          'Il te reste ${_mad(s.remaining)}$perDay.',
        );
      }
    }

    // Limites par catégorie dépassées.
    final List<CategoryLimitStatus> over = categoryLimitStatuses(
      ctx.expenses,
      a.period,
      limits,
    ).where((CategoryLimitStatus s) => s.isOver).toList();
    if (over.isNotEmpty) {
      lines.add(
        '⚠ Limites dépassées : ${over.map((s) => '${s.category} '
            '(+${DashboardHelpers.formatMad(-s.remainingMad)})').join(', ')}.',
      );
    }
    return ChatReply(text: lines.join('\n'), intent: ChatIntent.budgetRestant);
  }

  ChatReply _dominant(ChatAnalysis a, ChatContext ctx) {
    final String month = _monthText(a.period);
    final CategoryTotal? top = dominantCategoryOf(ctx.expenses, a.period);
    return ChatReply(
      intent: ChatIntent.categorieDominante,
      text: top == null
          ? 'Aucune dépense en $month, il n\'y a donc pas de catégorie '
                'principale.'
          : 'En $month, ta catégorie principale est ${top.category} : '
                '${_mad(top.amountMad)} (${top.percentText} du total).',
    );
  }

  ChatReply _comparison(ChatAnalysis a, ChatContext ctx) {
    // « Compare avec le mois dernier » : le mois dernier est la RÉFÉRENCE,
    // le mois analysé reste le mois en cours.
    final StatsPeriod period = a.saidPreviousMonth
        ? StatsPeriod.of(ctx.now)
        : a.period;
    final PeriodComparison c = compareWithPrevious(ctx.expenses, period);
    final String labelB = DashboardHelpers.monthLabel(period.key);
    final String labelA = DashboardHelpers.monthLabel(period.previous.key);

    if (a.categories.isNotEmpty) {
      final String category = a.categories.first;
      final CategoryDelta d = c.byCategory.firstWhere(
        (CategoryDelta d) => d.category == category,
        orElse: () => CategoryDelta(
          category: category,
          a: 0,
          b: 0,
          deltaMad: 0,
          deltaPct: null,
        ),
      );
      final String text = d.a == 0 && d.b == 0
          ? 'Aucune dépense en $category en ${labelB.toLowerCase()} ni en '
                '${labelA.toLowerCase()}.'
          : '$category : ${_mad(d.b)} en ${labelB.toLowerCase()} contre '
                '${_mad(d.a)} en ${labelA.toLowerCase()} '
                '(${deltaMadLabel(d.deltaMad)}, '
                '${deltaPctLabel(d.deltaPct, compared: d.b)}).';
      return ChatReply(text: text, intent: ChatIntent.comparaison);
    }

    if (c.totalA == 0 && c.totalB == 0) {
      return ChatReply(
        intent: ChatIntent.comparaison,
        text:
            'Aucune dépense en ${labelB.toLowerCase()} ni en '
            '${labelA.toLowerCase()}.',
      );
    }
    if (c.totalA == 0) {
      return ChatReply(
        intent: ChatIntent.comparaison,
        text:
            '$labelB : ${_mad(c.totalB)}. Aucune dépense en '
            '${labelA.toLowerCase()} (nouveau).',
      );
    }

    final StringBuffer text = StringBuffer(
      '$labelB : ${_mad(c.totalB)}. $labelA : ${_mad(c.totalA)}. '
      'Écart : ${deltaMadLabel(c.deltaMad)} '
      '(${deltaPctLabel(c.deltaPct, compared: c.totalB)}).',
    );
    CategoryDelta? rise;
    for (final CategoryDelta d in c.byCategory) {
      if (d.deltaMad > 0 && (rise == null || d.deltaMad > rise.deltaMad)) {
        rise = d;
      }
    }
    if (rise != null) {
      text.write(
        ' Plus forte hausse : ${rise.category} '
        '(${deltaMadLabel(rise.deltaMad)}).',
      );
    }
    return ChatReply(text: text.toString(), intent: ChatIntent.comparaison);
  }

  // -------------------------------------------------------------------------
  // Entités
  // -------------------------------------------------------------------------

  /// Catégories citées, dans l'ordre d'apparition (3 au maximum).
  List<String> _findCategories(
    String cleaned,
    String raw,
    String? Function(String text)? suggestCategory,
  ) {
    final String padded = ' $cleaned ';
    final List<({int at, String category})> found =
        <({int at, String category})>[];
    _categoryTerms.forEach((String term, String category) {
      final int at = padded.indexOf(' $term ');
      if (at >= 0) found.add((at: at, category: category));
    });
    found.sort((a, b) => a.at.compareTo(b.at));

    final List<String> result = <String>[];
    for (final ({int at, String category}) f in found) {
      if (!result.contains(f.category)) result.add(f.category);
      if (result.length == maxCategories) break;
    }
    if (result.isEmpty && suggestCategory != null) {
      final String? suggested = suggestCategory(raw);
      if (suggested != null) result.add(suggested);
    }
    return result;
  }

  _PeriodMatch _findPeriod(String cleaned, DateTime now) {
    final StatsPeriod current = StatsPeriod.of(now);
    if (_previousWords.any((String w) => containsKeyword(cleaned, w))) {
      return _PeriodMatch(
        current.previous,
        explicit: true,
        previousWords: true,
      );
    }
    for (final MapEntry<String, int> e in _monthNames.entries) {
      if (!containsKeyword(cleaned, e.key)) continue;
      final int month = e.value;
      final Match? year = RegExp(
        '(?:^| )${RegExp.escape(e.key)} (20[0-9]{2})(?: |\$)',
      ).firstMatch(cleaned);
      if (year != null) {
        final int y = int.parse(year.group(1)!);
        return _PeriodMatch(
          StatsPeriod(y, month),
          explicit: true,
          namedMonth: month,
          year: y,
        );
      }
      // Dernière occurrence de ce mois (mois courant compris).
      final int y = month <= now.month ? now.year : now.year - 1;
      return _PeriodMatch(
        StatsPeriod(y, month),
        explicit: true,
        namedMonth: month,
      );
    }
    final bool saidCurrent = _currentWords.any(
      (String w) => containsKeyword(cleaned, w),
    );
    return _PeriodMatch(current, explicit: saidCurrent);
  }

  // -------------------------------------------------------------------------
  // Utilitaires
  // -------------------------------------------------------------------------

  int _countIn(ChatContext ctx, StatsPeriod period, String category) =>
      expenseCountOf(ctx.expenses, period, category: category);

  static String _mad(double amount) => DashboardHelpers.formatMad(amount);

  static String _count(int n) => n == 1 ? '1 dépense' : '$n dépenses';

  /// « décembre 2026 ».
  static String _monthText(StatsPeriod p) =>
      DashboardHelpers.monthLabel(p.key).toLowerCase();

  /// Jours restants dans le mois (aujourd'hui compris), 0 si le mois
  /// n'est pas le mois en cours.
  static int _daysLeft(StatsPeriod p, DateTime now) {
    if (StatsPeriod.of(now) != p) return 0;
    final int days = DateTime(now.year, now.month + 1, 0).day;
    return days - now.day + 1;
  }

  static List<String> _cleanAll(Iterable<String> words) =>
      words.map(cleanText).where((String w) => w.isNotEmpty).toSet().toList();

  static Map<ChatIntent, List<String>> _cleanIntentKeywords(
    List<ChatLanguageRules> languages,
  ) {
    final Map<ChatIntent, Set<String>> merged = <ChatIntent, Set<String>>{};
    for (final ChatLanguageRules l in languages) {
      l.intentKeywords.forEach((ChatIntent intent, List<String> words) {
        merged.putIfAbsent(intent, () => <String>{}).addAll(
          words.map(cleanText).where((String w) => w.isNotEmpty),
        );
      });
    }
    return <ChatIntent, List<String>>{
      for (final MapEntry<ChatIntent, Set<String>> e in merged.entries)
        e.key: e.value.toList(),
    };
  }

  /// Noms des catégories (entiers et mot par mot) puis synonymes.
  static Map<String, String> _buildCategoryTerms(
    List<ChatLanguageRules> languages,
  ) {
    final Map<String, String> terms = <String, String>{};
    for (final String category in <String>[
      ...kCategories,
      kUnclassifiedCategory,
    ]) {
      final String full = cleanText(category);
      terms[full] = category;
      for (final String word in full.split(' ')) {
        if (word.length > 2 && !kCategoryNameStopWords.contains(word)) {
          terms.putIfAbsent(word, () => category);
        }
      }
    }
    for (final ChatLanguageRules l in languages) {
      l.categorySynonyms.forEach((String word, String category) {
        terms.putIfAbsent(cleanText(word), () => category);
      });
    }
    return terms;
  }
}

/// Montants trouvés dans le texte d'origine : « 2000 », « 2 000 »,
/// « 2000,50 », « 2.000 » (milliers), « -500 ». Un nombre suivi de « % »
/// est ignoré.
List<double> extractAmounts(String text) {
  final RegExp number = RegExp(
    r'(?<![\d.,])(-\s?)?(\d{1,3}(?:[   .]\d{3})+|\d+)'
    r'(?:[.,](\d{1,2}))?(?![\d.,]*\d)(?!\s*%)',
  );
  return <double>[
    for (final RegExpMatch m in number.allMatches(text))
      _toAmount(m.group(1) != null, m.group(2)!, m.group(3)),
  ];
}

double _toAmount(bool negative, String integer, String? decimals) {
  final String digits = integer.replaceAll(RegExp(r'[   .]'), '');
  final double value = double.parse(
    decimals == null ? digits : '$digits.$decimals',
  );
  return negative ? -value : value;
}

class _PeriodMatch {
  final StatsPeriod period;
  final bool explicit;
  final int? namedMonth;

  /// Année écrite par l'utilisateur (« novembre 2025 »), sinon null.
  final int? year;

  /// Vrai si la période vient de « mois dernier / mois précédent ».
  final bool previousWords;

  const _PeriodMatch(
    this.period, {
    required this.explicit,
    this.namedMonth,
    this.year,
    this.previousWords = false,
  });
}
