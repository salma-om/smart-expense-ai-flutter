import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/expense_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';

/// Écran Paramètres : définition du budget mensuel du mois en cours.
///
/// * Lecture via [context.watch] : la valeur affichée se met à jour
///   immédiatement après un enregistrement ou une suppression ;
/// * Actions via [context.read].
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// Mois géré par cette page (mois en cours).
  late final String _monthKey;

  final TextEditingController _budgetController = TextEditingController();

  /// Message d'erreur sous le champ, si la saisie est invalide.
  String? _error;

  @override
  void initState() {
    super.initState();
    _monthKey = ExpenseProvider.monthKeyOf(DateTime.now());
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  /// Lit un montant saisi avec virgule ou point.
  double? _parseAmount(String raw) {
    final String cleaned = raw.trim().replaceAll(' ', '').replaceAll(',', '.');
    return double.tryParse(cleaned);
  }

  /// Enregistre le budget du mois dans le provider.
  void _saveBudget() {
    final double? value = _parseAmount(_budgetController.text);
    if (value == null || value <= 0) {
      setState(() => _error = 'Saisis un montant supérieur à 0.');
      return;
    }

    context.read<ExpenseProvider>().setBudget(_monthKey, value);
    setState(() => _error = null);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Budget enregistré : ${_format(value)}.')),
    );
  }

  /// Supprime le budget du mois (retour à l'état « aucun budget »).
  void _deleteBudget() {
    context.read<ExpenseProvider>().deleteBudget(_monthKey);
    setState(() {
      _budgetController.clear();
      _error = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Budget supprimé.')),
    );
  }

  String _format(double amount) => DashboardHelpers.formatMad(amount);

  @override
  Widget build(BuildContext context) {
    // Écoute : la carte se rafraîchit dès que le provider change.
    final ExpenseProvider provider = context.watch<ExpenseProvider>();
    final bool hasBudget = provider.hasBudget(_monthKey);
    final double budget = provider.budgetFor(_monthKey);

    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text(
            'Budget mensuel',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Mois : ${DashboardHelpers.monthLabel(_monthKey)}',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 12),

          // --- Budget actuel --------------------------------------------
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  hasBudget
                      ? Icons.account_balance_wallet_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: hasBudget ? AppColors.blue : AppColors.muted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: hasBudget
                      ? Text(
                          'Budget actuel : ${_format(budget)}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        )
                      : const Text(
                          'Définissez votre budget mensuel',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.muted,
                          ),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // --- Champ de saisie ------------------------------------------
          TextField(
            key: const Key('budget-field'),
            controller: _budgetController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onSubmitted: (_) => _saveBudget(),
            decoration: InputDecoration(
              labelText: 'Budget mensuel (MAD)',
              hintText: '1000',
              border: const OutlineInputBorder(),
              errorText: _error,
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton(
                  key: const Key('save-budget'),
                  onPressed: _saveBudget,
                  child: const Text('Enregistrer'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  key: const Key('delete-budget'),
                  onPressed: hasBudget ? _deleteBudget : null,
                  child: const Text('Supprimer'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // --- Note -----------------------------------------------------
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: AppColors.muted,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Les montants sont en dirhams marocains (MAD). Le budget '
                  'sert de comparaison au dashboard et aux statistiques.',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.6,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
