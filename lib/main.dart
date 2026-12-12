import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/database_helper.dart';
import 'providers/auth_provider.dart';
import 'providers/expense_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/main_shell.dart';
import 'theme/app_theme.dart';

void main() {
  // Base et providers créés UNE SEULE fois, partagés par toutes les pages.
  final DatabaseHelper database = DatabaseHelper.instance;
  final ExpenseProvider expenses = ExpenseProvider(database: database);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ExpenseProvider>.value(value: expenses),
        ChangeNotifierProvider<AuthProvider>.value(
          value: AuthProvider(database, expenses),
        ),
      ],
      child: const SmartExpenseApp(),
    ),
  );
}

/// Racine de l'application : thème unique et choix de la page selon la
/// session. Sans utilisateur connecté, seul l'écran de connexion s'affiche :
/// le provider de dépenses est vide au démarrage et ne se remplit qu'après
/// l'ouverture d'une session.
class SmartExpenseApp extends StatelessWidget {
  const SmartExpenseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartExpense AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const _RootGate(),
    );
  }
}

class _RootGate extends StatefulWidget {
  const _RootGate();

  @override
  State<_RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<_RootGate> {
  @override
  void initState() {
    super.initState();
    // Restaure la session enregistrée (aucune au premier lancement).
    context.read<AuthProvider>().init();
  }

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();
    return switch (auth.status) {
      AuthStatus.checking => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      // Un seul ExpenseProvider, chargé avec SEULEMENT ses données.
      AuthStatus.signedIn => MainShell(
          onLogout: () => context.read<AuthProvider>().logout(),
        ),
      AuthStatus.signedOut => const AuthScreen(),
    };
  }
}
