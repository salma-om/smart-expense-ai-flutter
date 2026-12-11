import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/expense.dart';
import '../../providers/expense_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';

/// Formulaire d'ajout / modification d'une dépense.
///
/// * [expense] == null -> mode AJOUT (nouvel identifiant) ;
/// * [expense] != null -> mode MODIFICATION (l'identifiant est conservé).
///
/// Les puces de préremplissage ne remplissent que les champs : rien n'est
/// enregistré tant que l'utilisateur n'appuie pas sur « Enregistrer ».
class AddEditExpenseScreen extends StatefulWidget {
  /// Dépense à modifier, ou null pour une nouvelle dépense.
  final Expense? expense;

  const AddEditExpenseScreen({super.key, this.expense});

  /// Vrai en mode modification.
  bool get isEditing => expense != null;

  @override
  State<AddEditExpenseScreen> createState() => _AddEditExpenseScreenState();
}

/// Modèle de préremplissage : libellé, montant et catégorie.
class _Preset {
  final String description;
  final double amountMad;
  final String category;

  const _Preset(this.description, this.amountMad, this.category);
}

class _AddEditExpenseScreenState extends State<AddEditExpenseScreen> {
  /// Puces de préremplissage demandées par le cahier des charges.
  static const List<_Preset> _presets = <_Preset>[
    _Preset('Taxi vers ENIAD', 25, 'Transport'),
    _Preset('Restaurant', 60, 'Alimentation'),
    _Preset('Livres scolaires', 120, 'Études'),
    _Preset('Bus', 10, 'Transport'),
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();

  late String _category;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final Expense? expense = widget.expense;
    _descriptionController.text = expense?.description ?? '';
    _amountController.text =
        expense == null ? '' : _amountText(expense.amountMad);
    _category = expense?.category ?? DashboardHelpers.categories.first;
    _date = expense?.date ?? DateTime.now();
    _dateController.text = _dateText(_date);
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Aides de saisie
  // ---------------------------------------------------------------------------

  /// Montant affiché dans le champ : « 25 » plutôt que « 25.0 ».
  static String _amountText(double amount) {
    return amount == amount.roundToDouble()
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2).replaceAll('.', ',');
  }

  /// Date au format JJ/MM/AAAA (aucun package de localisation autorisé).
  static String _dateText(DateTime date) {
    final String day = date.day.toString().padLeft(2, '0');
    final String month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  /// Lit un montant saisi avec virgule ou point.
  static double? _parseAmount(String raw) {
    final String cleaned = raw.trim().replaceAll(' ', '').replaceAll(',', '.');
    return double.tryParse(cleaned);
  }

  /// Préremplit les champs sans rien enregistrer.
  void _applyPreset(_Preset preset) {
    setState(() {
      _descriptionController.text = preset.description;
      _amountController.text = _amountText(preset.amountMad);
      _category = preset.category;
    });
  }

  /// Ouvre le sélecteur de date.
  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _date = picked;
      _dateController.text = _dateText(picked);
    });
  }

  // ---------------------------------------------------------------------------
  // Enregistrement
  // ---------------------------------------------------------------------------

  /// Valide puis écrit dans le provider (read : action, pas d'écoute).
  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final double amount = _parseAmount(_amountController.text)!;
    final Expense expense = Expense(
      id: widget.expense?.id ??
          'exp-${DateTime.now().microsecondsSinceEpoch.toString()}',
      description: _descriptionController.text.trim(),
      amountMad: amount,
      date: _date,
      category: _category,
    );

    final ExpenseProvider provider = context.read<ExpenseProvider>();
    if (widget.isEditing) {
      provider.update(expense.id, expense);
    } else {
      provider.add(expense);
    }

    // Retour à la page précédente : le dashboard se rafraîchit tout seul.
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Modifier la dépense' : 'Nouvelle dépense',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            const Text(
              'Préremplissage rapide',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final _Preset preset in _presets)
                  ActionChip(
                    key: ValueKey<String>('preset-${preset.description}'),
                    label: Text(
                      '${preset.description} · '
                      '${_amountText(preset.amountMad)} MAD',
                    ),
                    onPressed: () => _applyPreset(preset),
                  ),
              ],
            ),
            const SizedBox(height: 24),

            // --- Description -------------------------------------------
            TextFormField(
              key: const Key('description-field'),
              controller: _descriptionController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Courses, taxi, livres…',
                border: OutlineInputBorder(),
              ),
              validator: (String? value) {
                if (value == null || value.trim().isEmpty) {
                  return 'La description est obligatoire.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // --- Montant -----------------------------------------------
            TextFormField(
              key: const Key('amount-field'),
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Montant (MAD)',
                border: OutlineInputBorder(),
              ),
              validator: (String? value) {
                final double? amount = _parseAmount(value ?? '');
                if (amount == null || amount <= 0) {
                  return 'Le montant doit être supérieur à 0.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // --- Catégorie ---------------------------------------------
            DropdownButtonFormField<String>(
              key: const Key('category-field'),
              value: _category,
              decoration: const InputDecoration(
                labelText: 'Catégorie',
                border: OutlineInputBorder(),
              ),
              items: <DropdownMenuItem<String>>[
                for (final String category in DashboardHelpers.categories)
                  DropdownMenuItem<String>(
                    value: category,
                    child: Text(category),
                  ),
              ],
              onChanged: (String? value) {
                if (value == null) return;
                setState(() => _category = value);
              },
            ),
            const SizedBox(height: 16),

            // --- Date --------------------------------------------------
            TextFormField(
              key: const Key('date-field'),
              controller: _dateController,
              readOnly: true,
              onTap: _pickDate,
              decoration: const InputDecoration(
                labelText: 'Date',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.calendar_today_rounded, size: 18),
              ),
            ),
            const SizedBox(height: 24),

            FilledButton(
              key: const Key('save-button'),
              onPressed: _save,
              child: Text(
                widget.isEditing ? 'Enregistrer les modifications' : 'Ajouter',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
