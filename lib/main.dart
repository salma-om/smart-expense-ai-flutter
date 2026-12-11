<<<<<<< HEAD
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/expense_provider.dart';
import 'screens/add_edit/add_edit_expense_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/expenses/expenses_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/statistics/statistics_screen.dart';
import 'theme/app_theme.dart';
=======

import 'package:flutter/material.dart';
import 'screens/add_expense_screen.dart';
>>>>>>> origin/feature/initial-app

void main() {
  runApp(const SmartExpenseApp());
}

<<<<<<< HEAD
/// Racine de l'application : expose [ExpenseProvider] à tout l'arbre via
/// ChangeNotifierProvider, pour que le dashboard se mette à jour
/// automatiquement quand les autres écrans modifient les données.
///
/// Le provider démarre VIDE : aucune donnée fictive, tout vient de la saisie.
=======
>>>>>>> origin/feature/initial-app
class SmartExpenseApp extends StatelessWidget {
  const SmartExpenseApp({super.key});

  @override
  Widget build(BuildContext context) {
<<<<<<< HEAD
    return ChangeNotifierProvider<ExpenseProvider>(
      create: (BuildContext context) => ExpenseProvider(),
      child: MaterialApp(
        title: 'SmartExpense AI',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const HomeShell(),
      ),
    );
  }
}

/// Navigation principale : tableau de bord, dépenses, statistiques et
/// paramètres, plus le bouton central qui ouvre le formulaire d'ajout.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// Onglet affiché : 0 = dashboard, 1 = dépenses, 2 = statistiques,
  /// 3 = paramètres. Le formulaire d'ajout est ouvert en route par-dessus.
  int _index = 0;

  /// Position de l'onglet courant dans la barre du bas (le bouton « Ajouter »
  /// occupe la position 2 et n'est jamais « sélectionné »).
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

  /// Ouvre le formulaire en mode ajout, par-dessus l'écran courant.
  void _openAddExpense() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const AddEditExpenseScreen(),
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
    // Les callbacks renvoient vers le bon onglet : le dashboard reste en
    // affichage seul et délègue toute navigation à ce shell.
    final List<Widget> screens = <Widget>[
      DashboardScreen(
        onSeeAllCategories: () => _go(2),
        onOpenSettings: () => _go(3),
        onSeeAllExpenses: () => _go(1),
      ),
      const ExpensesScreen(),
      const StatisticsScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: _BottomBar(
        index: _barIndex,
        onTap: _onTabSelected,
      ),
    );
  }
}

/// Barre de navigation inférieure de la maquette : 4 onglets + bouton
/// « Ajouter » central surélevé, bordure blanche et ombre douce.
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
                  color:
                      selected ? AppColors.blueSoft : Colors.transparent,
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
=======
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SmartExpense AI',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
        ),
        useMaterial3: true,
      ),
      home: const AddExpenseScreen(),
>>>>>>> origin/feature/initial-app
    );
  }
}
