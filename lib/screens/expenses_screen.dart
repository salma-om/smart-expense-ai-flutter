import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/expense_provider.dart';
import '../widgets/expense_tile.dart';
import '../widgets/filter_bar.dart';

class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ExpenseProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FC),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            // En-tête
            const Text(
              'Mes dépenses',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A2340),
              ),
            ),
            const SizedBox(height: 4),
            //const Text(
            //'Recherche, filtre et modifie tes dépenses.',
            //style: TextStyle(color: Colors.black54),
            //),
            const SizedBox(height: 16),

            // Recherche + filtres
            const FilterBar(),
            const SizedBox(height: 12),

            // Compteur + liste
            _content(context, p),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, ExpenseProvider p) {
    if (p.loading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (p.error != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text('Erreur : ${p.error}'),
      );
    }

    final total = p.total.toStringAsFixed(2).replaceAll('.', ',');

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${p.expenses.length} dépense(s)'),
            Text(
              '$total MAD',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (p.expenses.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Text('Aucune dépense trouvée'),
          )
        else
          Card(
            color: Colors.white,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Color(0xFFE3E7F5)),
            ),
            child: Column(
              children: [
                for (final e in p.expenses)
                  Dismissible(
                    key: ValueKey(e.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: Colors.red,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 16),
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    onDismissed: (_) {
                      p.deleteExpense(e.id!);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('« ${e.description} » supprimée'),
                        ),
                      );
                    },
                    child: Column(
                      children: [
                        ExpenseTile(expense: e),
                        const Divider(height: 1),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
