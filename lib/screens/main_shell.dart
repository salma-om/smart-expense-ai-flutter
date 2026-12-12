import 'package:flutter/material.dart';

import 'expenses_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 1; // 1 = Dépenses affiché au démarrage

  // Les 4 onglets (le bouton + n'est pas un onglet, il ouvre une page)
  final List<Widget> _pages = const [
    _PlaceholderPage(title: 'Accueil'),
    ExpensesScreen(),
    _PlaceholderPage(title: 'Statistiques'),
    _PlaceholderPage(title: 'Paramètres'),
  ];

  void _openAdd() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const _PlaceholderPage(title: 'Ajouter une dépense'),
      ),
    );
  }

  // Un onglet de la barre : icône + texte
  Widget _item(IconData icon, String label, int i) {
    final selected = _index == i;
    final primary = Theme.of(context).colorScheme.primary;
    final color = selected ? primary : Colors.grey;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _index = i),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFFE8EAF6)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Le bouton + rond au centre
  Widget _addButton() {
    final primary = Theme.of(context).colorScheme.primary;

    return Expanded(
      child: InkWell(
        onTap: _openAdd,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: primary,
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 3),
            const Text(
              'Ajouter',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack garde chaque page en vie (la recherche reste en place)
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 12)],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _item(Icons.grid_view_rounded, 'Accueil', 0),
                _item(Icons.receipt_long, 'Dépenses', 1),
                _addButton(),
                _item(Icons.bar_chart, 'Statistiques', 2),
                _item(Icons.tune, 'Paramètres', 3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Page vide temporaire pour les écrans pas encore faits.
class _PlaceholderPage extends StatelessWidget {
  final String title;

  const _PlaceholderPage({required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text('$title : à venir')),
    );
  }
}
