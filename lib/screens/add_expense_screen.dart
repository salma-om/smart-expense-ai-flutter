import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../ml/category_ai.dart';
import '../ml/category_suggestion.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../theme/app_theme.dart';
import '../utils/dashboard_helpers.dart';
import '../widgets/app_top_bar.dart';
import 'chatbot/chatbot_screen.dart';



class AddExpenseScreen extends StatefulWidget {
  final Expense? expense;

  const AddExpenseScreen({super.key, this.expense});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  // Contrôleurs des champs de saisie.
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController amountController = TextEditingController();

  // Date choisie par défaut : aujourd'hui.
  DateTime selectedDate = DateTime.now();

  // Catégorie retenue (celle qui sera enregistrée).
  String? selectedCategory;

  // Résultat de la simulation par mots-clés (indépendant du choix manuel).
  String? suggestedCategory;

  // Vrai si l'utilisateur a choisi la catégorie lui-même.
  bool isManualCategory = false;

  // Message d'erreur affiché sous les champs (null = pas d'erreur).
  String? errorMessage;

  // Catégories de base + catégories créées par l'utilisateur.
  List<String> get categories => context.read<ExpenseProvider>().allCategories;

  // Suggestion de l'IA locale (LLM + lexique), calculée après une pause
  // dans la saisie pour ne pas solliciter le modèle à chaque lettre.
  CategorySuggestion? aiSuggestion;
  bool aiLoading = false;
  Timer? _aiDebounce;
  int _aiRequest = 0;

  /// Mode modification (une dépense a été fournie).
  bool get isEditing => widget.expense != null;

  @override
  void initState() {
    super.initState();

    // Mode modification : pré-remplir avec la dépense existante.
    final Expense? expense = widget.expense;
    if (expense != null) {
      descriptionController.text = expense.description;
      amountController.text =
          expense.amountMad.toStringAsFixed(2).replaceAll('.', ',');
      selectedDate = expense.date;
      // Catégorie enregistrée : pré-remplie si elle est reconnue.
      selectedCategory = categories.contains(expense.category)
          ? expense.category
          : null;
      suggestedCategory = context.read<ExpenseProvider>()
          .settings.suggestCategory(expense.description);
      // Une catégorie enregistrée peut différer des règles de cette session.
      isManualCategory =
          selectedCategory != null && selectedCategory != suggestedCategory;
      // Après le premier affichage (setState interdit dans initState).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scheduleAi(expense.description, delay: Duration.zero);
      });
    }
    // Charge le modèle puis lui fait lire les consignes à l'avance, pendant
    // que l'utilisateur tape, pour que la première suggestion soit rapide.
    final List<String> cats = categories;
    unawaited(CategoryAi.instance.prime(cats).then((_) {
      if (mounted) setState(() {});
    }));
  }

  // ==============================
  // SUGGESTION IA
  // ==============================
  void _scheduleAi(String description, {Duration? delay}) {
    _aiDebounce?.cancel();
    final String text = description.trim();
    if (text.length < 2) {
      setState(() {
        aiSuggestion = null;
        aiLoading = false;
      });
      return;
    }
    _aiDebounce = Timer(
      delay ?? const Duration(milliseconds: 900),
      () => _askAi(text),
    );
  }

  Future<void> _askAi(String text) async {
    final int request = ++_aiRequest;
    final ExpenseProvider provider = context.read<ExpenseProvider>();
    // Une règle définie par l'utilisateur prime sur l'IA (choix explicite).
    final String? ruled = provider.settings.suggestFromUserRules(text);
    if (ruled != null) {
      setState(() {
        aiLoading = false;
        aiSuggestion = CategorySuggestion(
          kind: SuggestionKind.existing,
          source: SuggestionSource.rules,
          category: ruled,
        );
        suggestedCategory = ruled;
        if (!isManualCategory) selectedCategory = ruled;
      });
      return;
    }
    setState(() => aiLoading = true);
    final CategorySuggestion result = await CategoryAi.instance.suggest(
      text,
      provider.allCategories,
      rulesFallback: provider.settings.suggestCategory,
    );
    // Une réponse arrivée après une nouvelle frappe est ignorée.
    if (!mounted || request != _aiRequest) return;
    setState(() {
      aiLoading = false;
      aiSuggestion = result;
      suggestedCategory =
          result.kind == SuggestionKind.existing ? result.category : null;
      if (!isManualCategory) selectedCategory = suggestedCategory;
    });
  }

  /// Crée la catégorie (après confirmation) et la sélectionne.
  void _createCategory(String name) {
    final ExpenseProvider provider = context.read<ExpenseProvider>();
    final String? error = provider.addCustomCategory(name);
    if (error != null) {
      setState(() => errorMessage = error);
      return;
    }
    final String created = provider.allCategories.last;
    setState(() {
      selectedCategory = created;
      suggestedCategory = created;
      isManualCategory = false;
      errorMessage = null;
      aiSuggestion = CategorySuggestion(
        kind: SuggestionKind.existing,
        source: aiSuggestion?.source ?? SuggestionSource.llm,
        category: created,
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Catégorie « $created » créée.')),
    );
  }

  /// Laisse l'utilisateur modifier le nom proposé avant de créer.
  Future<void> _renameAndCreate(String proposed) async {
    final TextEditingController controller =
        TextEditingController(text: proposed);
    final String? name = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Nom de la nouvelle catégorie'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          decoration: const InputDecoration(hintText: 'Ex. Animaux'),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Créer'),
          ),
        ],
      ),
    );
    // Pas de dispose() ici : l'animation de fermeture du dialogue utilise
    // encore le contrôleur ; il sera libéré par le ramasse-miettes.
    if (name != null && name.isNotEmpty && mounted) _createCategory(name);
  }

  // ==============================
  // ENREGISTRER (ajout ou modification)
  // ==============================
  void _saveExpense() {
    final String description = descriptionController.text.trim();

    final double? amount = DashboardHelpers.parsePositiveMad(
      amountController.text,
    );

    // Validation, comme dans la maquette HTML.
    String? error;
    if (description.isEmpty) {
      error = 'La description est obligatoire.';
    } else if (amount == null) {
      error = 'Saisis un montant positif jusqu’à 10 000 000 MAD, '
          'avec deux décimales maximum.';
    } else if (selectedCategory == null) {
      error = 'Choisis une catégorie.';
    }
    if (error != null) {
      setState(() => errorMessage = error);
      return;
    }

    final ExpenseProvider provider = context.read<ExpenseProvider>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final NavigatorState navigator = Navigator.of(context);

    if (isEditing) {
      // Remplace la dépense : la liste et le dashboard se rafraîchissent.
      provider.update(
        widget.expense!.id!,
        Expense(
          description: description,
          amountMad: amount!,
          date: selectedDate,
          category: selectedCategory!,
        ),
      );
      messenger.showSnackBar(
        const SnackBar(content: Text('Modifications enregistrées.')),
      );
    } else {
      provider.add(Expense(
        description: description,
        amountMad: amount!,
        date: selectedDate,
        category: selectedCategory!,
      ));
      messenger.showSnackBar(
        const SnackBar(content: Text('Dépense ajoutée.')),
      );
    }

    // Retour à la page précédente (liste des dépenses ou dashboard).
    navigator.pop();
  }

  // ==============================
  // SUPPRIMER (mode modification)
  // ==============================
  Future<void> _confirmDelete() async {
    final Expense? expense = widget.expense;
    if (expense == null) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(23)),
        title: const Text('Supprimer la dépense ?'),
        content: Text(
          '« ${expense.description} » · '
          '${DashboardHelpers.formatMad(expense.amountMad)}. '
          'Cette suppression est définitive et les totaux seront recalculés.',
          style: const TextStyle(
            fontSize: 12,
            height: 1.7,
            color: AppColors.muted,
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!mounted) return;

    context.read<ExpenseProvider>().deleteExpense(expense.id!);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Dépense supprimée.')),
    );
    Navigator.of(context).pop();
  }

  // ==============================
  // CHOISIR UNE DATE
  // ==============================
  Future<void> _selectDate() async {
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

    if (date != null) {
      setState(() {
        selectedDate = date;
      });
    }
  }

  // ==============================
  // LIBERER LES CONTROLEURS
  // ==============================
  @override
  void dispose() {
    _aiDebounce?.cancel();
    descriptionController.dispose();
    amountController.dispose();
    super.dispose();
  }

  // ==============================
  // PIÈCES D'INTERFACE
  // ==============================

  /// Bordure commune aux champs (style maquette).
  OutlineInputBorder _border([Color color = const Color(0xFFDCE3F0)]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: BorderSide(color: color),
    );
  }

  InputDecoration _input(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF8492A9)),
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: _border(),
      enabledBorder: _border(),
      focusedBorder: _border(const Color(0xFF7E9CFF)),
    );
  }

  /// Libellé 11 px au-dessus d'un champ.
  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
    );
  }

  /// Ouvre l'assistant conversationnel par-dessus le formulaire.
  void _openChat() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const ChatbotScreen(),
      ),
    );
  }

  /// Bouton retour (coin droit du titre).
  Widget _backButton() {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).maybePop(),
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.line),
          ),
          child: const Icon(
            Icons.arrow_back_rounded,
            size: 18,
            color: AppColors.ink,
          ),
        ),
      ),
    );
  }

  /// Champ date au format jj/mm/aaaa (sélecteur natif au tap).
  Widget _dateField() {
    final String day = selectedDate.day.toString().padLeft(2, '0');
    final String month = selectedDate.month.toString().padLeft(2, '0');

    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: _selectDate,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: const Color(0xFFDCE3F0)),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                '$day/$month/${selectedDate.year}',
                style: const TextStyle(fontSize: 12, color: AppColors.ink),
              ),
            ),
            const Icon(
              Icons.calendar_month_rounded,
              size: 18,
              color: Color(0xFF8492A9),
            ),
          ],
        ),
      ),
    );
  }

  /// Carte de suggestion : IA locale (LLM + lexique), sinon mots-clés.
  /// Recalculée après chaque pause de saisie, en ajout COMME en modification.
  Widget _suggestionCard() {
    final CategorySuggestion? ai = aiSuggestion;
    final bool isNew = ai?.kind == SuggestionKind.newCategory;
    final bool isUnknown = ai?.kind == SuggestionKind.unknown;
    final String newName = isNew ? ai!.category! : '';

    String heading;
    String message;
    if (isNew) {
      heading = 'Nouvelle catégorie suggérée : $newName';
      message = 'Aucune de tes catégories ne correspond. Tu peux créer '
          '« $newName », modifier son nom, ou choisir une catégorie '
          'existante ci-dessous.';
    } else if (isUnknown && ai!.source == SuggestionSource.rules) {
      // Le lexique n'a rien reconnu : ce n'est PAS la description qui est
      // en cause, c'est seulement que l'IA n'a pas (encore) répondu.
      heading = 'Pas encore de suggestion';
      message = CategoryAi.instance.isReady
          ? 'L\'IA locale n\'a pas répondu à temps. Choisis une catégorie '
              'ci-dessous ou retape la description.'
          : 'L\'IA locale se charge encore. Choisis une catégorie ci-dessous '
              'ou attends quelques secondes.';
    } else if (isUnknown) {
      heading = CategoryAi.unknownLabel;
      message = 'Description insuffisante. Précise-la (ex. « Taxi vers la '
          'fac ») ou choisis une catégorie manuellement.';
    } else if (suggestedCategory != null) {
      heading = suggestedCategory!;
      message = isManualCategory
          ? 'Suggestion : $suggestedCategory'
          : 'Suggestion automatique : $suggestedCategory';
    } else if (selectedCategory != null) {
      heading = 'Aucune suggestion';
      message = 'Catégorie retenue : $selectedCategory.';
    } else {
      heading = 'Aucune suggestion';
      message = 'Décris ta dépense (ex. « Croquettes pour mon chat », '
          '« Recharge inwi ») pour obtenir une suggestion.';
    }

    // La suggestion n'est pas la catégorie retenue : bouton pour l'appliquer.
    final bool canApplySuggested = !isNew &&
        suggestedCategory != null &&
        selectedCategory != suggestedCategory;

    final ButtonStyle buttonStyle = OutlinedButton.styleFrom(
      foregroundColor: AppColors.blue,
      backgroundColor: Colors.white,
      side: const BorderSide(color: Color(0xFFD5E0FC)),
      minimumSize: const Size(0, 36),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF2FF),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFD5E0FC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  heading,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (aiLoading)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            aiLoading ? 'Analyse par l\'IA…  $message' : message,
            style: const TextStyle(
              fontSize: 11,
              height: 1.7,
              color: Color(0xFF627594),
            ),
          ),
          if (ai != null && !aiLoading) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              ai.source == SuggestionSource.llm &&
                      CategoryAi.instance.modelName != null
                  ? 'Source : ${ai.sourceLabel} (${CategoryAi.instance.modelName})'
                  : 'Source : ${ai.sourceLabel}',
              style: const TextStyle(fontSize: 10, color: Color(0xFF8492A9)),
            ),
          ],
          if (isNew) ...<Widget>[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: () => _createCategory(newName),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: Text('Créer « $newName »'),
                  style: buttonStyle,
                ),
                OutlinedButton.icon(
                  onPressed: () => _renameAndCreate(newName),
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: const Text('Modifier le nom'),
                  style: buttonStyle,
                ),
              ],
            ),
          ],
          if (canApplySuggested) ...<Widget>[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  selectedCategory = suggestedCategory;
                  isManualCategory = false;
                });
              },
              icon: const Icon(Icons.check_rounded, size: 16),
              label: const Text('Utiliser cette catégorie'),
              style: buttonStyle,
            ),
          ],
        ],
      ),
    );
  }

  /// Liste déroulante « Catégorie retenue ».
  Widget _categoryField() {
    return InputDecorator(
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: _border(),
        enabledBorder: _border(),
        focusedBorder: _border(const Color(0xFF7E9CFF)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedCategory,
          isExpanded: true,
          hint: const Text(
            'Choisir une catégorie',
            style: TextStyle(fontSize: 12, color: Color(0xFF8492A9)),
          ),
          items: categories.map((String category) {
            return DropdownMenuItem<String>(
              value: category,
              child: Text(
                category,
                style: const TextStyle(fontSize: 12, color: AppColors.ink),
              ),
            );
          }).toList(),
          onChanged: (String? value) {
            setState(() {
              selectedCategory = value;
              isManualCategory = true;
              errorMessage = null;
            });
          },
        ),
      ),
    );
  }

  // ==============================
  // INTERFACE
  // ==============================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Barre de marque commune à toutes les pages + accès assistant.
      appBar: AppTopBar(onAssistant: _openChat),
      body: SafeArea(
        // La barre du haut gère déjà la zone de statut.
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
              children: <Widget>[
                // En-tête : titre + sous-titre + retour.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            isEditing
                                ? 'Modifier la dépense'
                                : 'Nouvelle dépense',
                            style: const TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1,
                              height: 1.2,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isEditing
                                ? 'Corrige les informations et enregistre.'
                                : 'Quelques détails, et tout se met à jour.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _backButton(),
                  ],
                ),
                const SizedBox(height: 18),

                // Champs principaux dans une carte blanche.
                Container(
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _label('Description'),
                      const SizedBox(height: 6),

                      // Description : la simulation et la catégorie suivent.
                      TextField(
                        controller: descriptionController,
                        onChanged: (String value) {
                          setState(() {
                            // La simulation est TOUJOURS recalculée.
                            suggestedCategory = context.read<ExpenseProvider>()
                                .settings.suggestCategory(value);
                            // Catégorie mise à jour automatiquement, sauf si
                            // l'utilisateur l'a choisie manuellement.
                            if (!isManualCategory) {
                              selectedCategory = suggestedCategory;
                            }
                            errorMessage = null;
                          });
                          // Puis l'IA affine après une courte pause.
                          _scheduleAi(value);
                        },
                        decoration: _input('Ex. Bus vers ENIAD'),
                      ),
                      const SizedBox(height: 17),

                      _label('Montant en MAD'),
                      const SizedBox(height: 6),
                      TextField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() => errorMessage = null),
                        decoration: _input('Ex. 25,50'),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Montant strictement positif, deux décimales maximum.',
                        style: TextStyle(
                          fontSize: 10,
                          height: 1.6,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 17),

                      _label('Date de la dépense'),
                      const SizedBox(height: 6),
                      _dateField(),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Suggestion de catégorie.
                _suggestionCard(),
                const SizedBox(height: 16),

                _label('Catégorie retenue'),
                const SizedBox(height: 6),
                _categoryField(),

                // Note de catégorie manuelle (ajout ET modification).
                if (isManualCategory) ...<Widget>[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF6E7),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: const Color(0xFFEFDFBF)),
                    ),
                    child: const Text(
                      'Ta catégorie manuelle prime sur la suggestion.',
                      style: TextStyle(
                        fontSize: 10,
                        color: Color(0xFF8A6228),
                      ),
                    ),
                  ),
                ],

                // Erreur de saisie.
                if (errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      errorMessage!,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.6,
                        color: AppColors.red,
                      ),
                    ),
                  ),

                const SizedBox(height: 20),

                // ==============================
                // BOUTON ENREGISTRER
                // ==============================
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: _saveExpense,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      isEditing
                          ? 'Enregistrer les modifications'
                          : 'Enregistrer la dépense',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.blue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

                // Suppression (mode modification seulement).
                if (isEditing) ...<Widget>[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: OutlinedButton.icon(
                      onPressed: _confirmDelete,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                      ),
                      label: const Text(
                        'Supprimer la dépense',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.red,
                        backgroundColor: const Color(0xFFFFF4F6),
                        side: const BorderSide(color: Color(0xFFF1D8DF)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                // Note de bas de page : dit honnêtement ce qui tourne.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        CategoryAi.instance.isLoading
                            ? 'Chargement de l\'IA locale… (environ 30 s, une '
                                'fois par ouverture). En attendant : lexique.'
                            : CategoryAi.instance.isReady
                            ? 'Suggestion par IA locale '
                                '(${CategoryAi.instance.modelName}), exécutée '
                                'sur le téléphone, sans Internet.'
                            : 'Modèle IA non chargé : suggestion par lexique '
                                'et mots-clés (simulation locale).',
                        style: const TextStyle(
                          fontSize: 10,
                          height: 1.6,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
