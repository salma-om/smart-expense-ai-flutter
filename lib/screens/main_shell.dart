import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../theme/app_theme.dart';
import '../widgets/app_top_bar.dart';
import 'add_expense_screen.dart';
import 'chatbot/chatbot_screen.dart';
import 'dashboard_screen.dart';
import 'expenses_screen.dart';
import 'settings_screen.dart';
import 'statistics_screen.dart';


class MainShell extends StatefulWidget {
  const MainShell({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  /// Onglet affiché : 0 = accueil (dashboard), 1 = dépenses,
  /// 2 = statistiques, 3 = paramètres.
  int _index = 0;
  final _settingsScrollController = ScrollController();

  @override
  void dispose() {
    _settingsScrollController.dispose();
    super.dispose();
  }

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
    FocusScope.of(context).unfocus();
    setState(() => _index = index);
  }

  void _openBudgetSettings() {
    _go(3);
    if (_settingsScrollController.hasClients) {
      _settingsScrollController.jumpTo(0);
    }
  }

  /// Ouvre le formulaire d'ajout par-dessus l'écran courant.
  void _openAddExpense() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const AddExpenseScreen(),
      ),
    );
  }

  /// Ouvre l'assistant conversationnel par-dessus l'écran courant.
  void _openChat() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const ChatbotScreen(),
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
        onOpenSettings: _openBudgetSettings,
        onEditExpense: _openEditor,
      ),
      const ExpensesScreen(),
      StatisticsScreen(onOpenSettings: _openBudgetSettings),
      SettingsScreen(scrollController: _settingsScrollController),
    ];

    return Scaffold(
      // Barre de marque commune aux quatre onglets + accès assistant.
      appBar: AppTopBar(
        trailing: _logoutButton(),
        onAssistant: _openChat,
      ),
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
      icon: Icon(
        Icons.logout_rounded,
        size: 19,
        color: context.colors.ink,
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
      color: context.colors.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.colors.line)),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: context.colors.ink.withAlpha(8),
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
                _tab(context, 0, Icons.home_rounded, 'Accueil'),
                _tab(context, 1, Icons.receipt_long_rounded, 'Dépenses'),
                _addTab(context, 2),
                _tab(context, 3, Icons.bar_chart_rounded, 'Stats'),
                _tab(context, 4, Icons.tune_rounded, 'Paramètres'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Onglet standard : pilule d'icône + libellé, actif = bleu.
  Widget _tab(
    BuildContext context,
    int tabIndex,
    IconData icon,
    String label,
  ) {
    final bool selected = index == tabIndex;
    final Color color = selected ? AppColors.blue : context.colors.muted;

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
                  color: selected ? context.colors.blueSoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(height: 3),
              // Une seule ligne : le libellé rétrécit s'il manque de place
              // (petits écrans, grand texte d'accessibilité).
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Bouton central « Ajouter » : carré bleu surélevé, bordure blanche.
  Widget _addTab(BuildContext context, int tabIndex) {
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
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Ajouter',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: context.colors.muted,
                    ),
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
