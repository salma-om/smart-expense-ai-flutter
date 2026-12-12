import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../theme/app_theme.dart';
import '../widgets/app_top_bar.dart';
import 'add_expense_screen.dart';
import 'dashboard_screen.dart';
import 'expenses_screen.dart';

/// Shell de navigation : 4 onglets + bouton central « Ajouter ».
///
/// Statistiques et Paramètres sont des pages VIDES volontaires : elles sont
/// en préparation par les autres membres du groupe. Le shell les affiche
/// simplement en attendant (aucune logique ici pour eux).
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.onLogout});

  /// Déconnexion, branché par `main.dart`. Null (tests, pages sans session) :
  /// aucun bouton n'est alors affiché dans la barre du haut.
  final VoidCallback? onLogout;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  /// Onglet affiché : 0 = accueil (dashboard), 1 = dépenses,
  /// 2 = statistiques, 3 = paramètres.
  int _index = 0;

  /// Position de l'onglet courant dans la barre du bas (le bouton
  /// « Ajouter » occupe la position 2 et n'est jamais « sélectionné »).
  int get _barIndex => switch (_index) {
        0 => 0,
        1 => 1,
        2 => 3,
        3 => 4,
        _ => 0,
      };

  void _go(int index) {
    if (index == _index) return;
    setState(() => _index = index);
  }

  /// Ouvre le formulaire d'ajout par-dessus l'écran courant.
  void _openAddExpense() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const AddExpenseScreen(),
      ),
    );
  }

  /// Ouvre la fiche de MODIFICATION d'une dépense (tap depuis le dashboard).
  void _openEditor(Expense expense) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => AddExpenseScreen(expense: expense),
      ),
    );
  }

  /// Gère les 5 positions de la barre : 2 = formulaire, le reste = onglets.
  void _onTabSelected(int barIndex) {
    switch (barIndex) {
      case 2:
        _openAddExpense();
        return;
      case 3:
        _go(2); // Statistiques
        return;
      case 4:
        _go(3); // Paramètres
        return;
      default:
        _go(barIndex); // Accueil / Dépenses
    }
  }

  @override
  Widget build(BuildContext context) {
    // Le dashboard reste en AFFICHAGE SEUL : il délègue toute navigation
    // à ce shell via les callbacks ci-dessous.
    final List<Widget> screens = <Widget>[
      DashboardScreen(
        onSeeAllCategories: () => _go(2),
        onSeeAllExpenses: () => _go(1),
        onOpenSettings: () => _go(3),
        onEditExpense: _openEditor,
      ),
      const ExpensesScreen(),
      const _EmptyTab(title: 'Statistiques'),
      const _EmptyTab(title: 'Paramètres'),
    ];

    return Scaffold(
      // Barre de marque commune aux quatre onglets + déconnexion.
      appBar: AppTopBar(trailing: _logoutButton()),
      body: MediaQuery.removePadding(
        context: context,
        // La barre du haut gère déjà la zone de statut : pas de double marge.
        removeTop: true,
        child: IndexedStack(index: _index, children: screens),
      ),
      bottomNavigationBar: _BottomBar(
        index: _barIndex,
        onTap: _onTabSelected,
      ),
    );
  }

  /// Bouton de déconnexion (icône seule, en haut à droite).
  /// Vide la mémoire du provider puis renvoie à l'écran de connexion.
  Widget? _logoutButton() {
    final VoidCallback? logout = widget.onLogout;
    if (logout == null) return null;
    return IconButton(
      onPressed: logout,
      tooltip: 'Se déconnecter',
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      icon: const Icon(
        Icons.logout_rounded,
        size: 19,
        color: AppColors.ink,
      ),
    );
  }
}

/// Page vide des onglets en préparation (Statistiques, Paramètres).
/// Rien à faire dessus : les autres membres du groupe les rempliront.
class _EmptyTab extends StatelessWidget {
  final String title;

  const _EmptyTab({required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.construction_rounded,
                size: 42,
                color: AppColors.muted,
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Page en préparation par l\'équipe.',
                style: TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Barre de navigation inférieure : 4 onglets + bouton central surélevé.
class _BottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;

  const _BottomBar({required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: Container(
        decoration: BoxDecoration(
          border: const Border(top: BorderSide(color: AppColors.line)),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppColors.ink.withAlpha(8),
              blurRadius: 24,
              offset: const Offset(0, -8),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 66,
            child: Row(
              children: <Widget>[
                _tab(0, Icons.home_rounded, 'Accueil'),
                _tab(1, Icons.receipt_long_rounded, 'Dépenses'),
                _addTab(2),
                _tab(3, Icons.bar_chart_rounded, 'Stats'),
                _tab(4, Icons.tune_rounded, 'Paramètres'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Onglet standard : pilule d'icône + libellé, actif = bleu.
  Widget _tab(int tabIndex, IconData icon, String label) {
    final bool selected = index == tabIndex;
    final Color color = selected ? AppColors.blue : const Color(0xFF7D8BA0);

    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        child: InkResponse(
          key: ValueKey<String>('tab-$label'),
          onTap: () => onTap(tabIndex),
          radius: 28,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 42,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? AppColors.blueSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Bouton central « Ajouter » : carré bleu surélevé, bordure blanche.
  Widget _addTab(int tabIndex) {
    return Expanded(
      child: Semantics(
        button: true,
        label: 'Ajouter une dépense',
        child: InkResponse(
          key: const Key('tab-add'),
          onTap: () => onTap(tabIndex),
          radius: 30,
          child: SizedBox(
            height: 66,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Transform.translate(
                  offset: const Offset(0, -12),
                  child: Container(
                    width: 48,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.blue,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.white, width: 4),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: AppColors.blue.withAlpha(60),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Ajouter',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF7D8BA0),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
