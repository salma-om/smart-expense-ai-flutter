
import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../data/category_rules.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {

  // Contrôleurs des champs de saisie.
  final TextEditingController descriptionController =
      TextEditingController();

  final TextEditingController amountController =
      TextEditingController();

  // Date choisie par défaut : aujourd'hui.
  DateTime selectedDate = DateTime.now();

  // Catégorie actuellement sélectionnée.
  String? selectedCategory;

  // Indique si l'utilisateur a choisi lui-même la catégorie.
  bool isManualCategory = false;

  // Liste des catégories disponibles.
    // Les catégories sont récupérées automatiquement depuis le dictionnaire.
// Set permet d'éviter les doublons.
final List<String> categories = {
  ...categoryRules.map((rule) => rule.category),
  'Autres',
}.toList();
  // Liste temporaire des dépenses ajoutées.
  final List<Expense> expenses = [];

  // ==============================
  // ENREGISTRER UNE DEPENSE
  // ==============================
  void _saveExpense() {

    final description = descriptionController.text.trim();

    // Accepte 25.50 ou 25,50.
    final amountText = amountController.text
        .trim()
        .replaceAll(',', '.');

    final amount = double.tryParse(amountText);

    // Vérifier la description.
    if (description.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez saisir une description.'),
        ),
      );
      return;
    }

    // Vérifier le montant.
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le montant doit être supérieur à zéro.'),
        ),
      );
      return;
    }

    // Vérifier la catégorie.
    if (selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez choisir une catégorie.'),
        ),
      );
      return;
    }

    // Créer l'objet Expense.
    final newExpense = Expense(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      description: description,
      amountMad: amount,
      date: selectedDate,
      category: selectedCategory!,
    );

    // Ajouter la dépense à la liste.
    setState(() {
      expenses.add(newExpense);

      // Réinitialiser les champs.
      descriptionController.clear();
      amountController.clear();

      selectedCategory = null;
      selectedDate = DateTime.now();

      isManualCategory = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Dépense ajoutée avec succès !'),
        backgroundColor: Colors.green,
      ),
    );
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
    descriptionController.dispose();
    amountController.dispose();

    super.dispose();
  }

  // ==============================
  // INTERFACE
  // ==============================
  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(
        title: const Text('Ajouter une dépense'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),

      body: SingleChildScrollView(

        padding: const EdgeInsets.all(20),

        child: Column(

          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            const Text(
              'Nouvelle dépense',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 25),

            // ==============================
            // DESCRIPTION
            // ==============================

            const Text('Description'),

            const SizedBox(height: 8),

            TextField(

              controller: descriptionController,

              // Détection automatique de la catégorie.
              onChanged: (value) {

                if (!isManualCategory) {

                  setState(() {
                    selectedCategory = suggestCategory(value);
                  });

                }
              },

              decoration: const InputDecoration(
                hintText: 'Exemple : Taxi vers ENIAD',
                prefixIcon: Icon(Icons.description),
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            // ==============================
            // MONTANT
            // ==============================

            const Text('Montant (MAD)'),

            const SizedBox(height: 8),

            TextField(

              controller: amountController,

              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),

              decoration: const InputDecoration(
                hintText: 'Exemple : 25.00',
                prefixIcon: Icon(Icons.payments),
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 20),

            // ==============================
            // DATE
            // ==============================

            const Text('Date de la dépense'),

            const SizedBox(height: 8),

            OutlinedButton.icon(

              onPressed: _selectDate,

              icon: const Icon(Icons.calendar_month),

              label: Text(
                '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
              ),
            ),

            const SizedBox(height: 20),

            // ==============================
            // CATEGORIE
            // ==============================

            const Text('Catégorie'),

            const SizedBox(height: 8),

          DropdownButtonFormField<String>(
  value: selectedCategory,

  decoration: const InputDecoration(
    border: OutlineInputBorder(),
    prefixIcon: Icon(Icons.category),
    hintText: 'Choisir une catégorie',
  ),

  items: categories.map((category) {
    return DropdownMenuItem<String>(
      value: category,
      child: Text(category),
    );
  }).toList(),

  onChanged: (value) {
    setState(() {
      selectedCategory = value;
      isManualCategory = true;
    });
  },
),

            const SizedBox(height: 10),

            // Information sur la suggestion automatique.
            Row(
              children: [

                const Icon(
                  Icons.auto_awesome,
                  color: Colors.indigo,
                  size: 18,
                ),

                const SizedBox(width: 8),

                Expanded(
                  child: Text(
                    isManualCategory
                        ? 'Catégorie choisie manuellement.'
                        : selectedCategory != null
                            ? 'Suggestion automatique : $selectedCategory'
                            : 'Aucune suggestion. Choisissez une catégorie.',
                    style: const TextStyle(
                      color: Colors.indigo,
                      fontSize: 13,
                    ),
                  ),
                ),

              ],
            ),

            const SizedBox(height: 8),

            const Text(
              'Classification par mots-clés : simulation locale.',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),

            const SizedBox(height: 30),

            // ==============================
            // BOUTON ENREGISTRER
            // ==============================

            SizedBox(

              width: double.infinity,
              height: 50,

              child: ElevatedButton.icon(

                onPressed: _saveExpense,

                icon: const Icon(Icons.save),

                label: const Text(
                  'Enregistrer la dépense',
                  style: TextStyle(fontSize: 16),
                ),

                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 25),

            // ==============================
            // AFFICHER LES DEPENSES AJOUTEES
            // ==============================

            Text(
              'Dépenses ajoutées : ${expenses.length}',

              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            ...expenses.map((expense) {

              return Card(

                child: ListTile(

                  leading: const Icon(
                    Icons.receipt_long,
                    color: Colors.indigo,
                  ),

                  title: Text(expense.description),

                  subtitle: Text(
                    '${expense.category} • '
                    '${expense.date.day}/${expense.date.month}/${expense.date.year}',
                  ),

                  trailing: Text(
                    '${expense.amountMad.toStringAsFixed(2)} MAD',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );

            }),

          ],
        ),
      ),
    );
  }
}
