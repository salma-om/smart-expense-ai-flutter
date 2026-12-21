import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/database_helper.dart';
import 'providers/auth_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/expense_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/main_shell.dart';
import 'services/chat_api_service.dart';
import 'theme/app_theme.dart';

void main() {
  final DatabaseHelper database = DatabaseHelper.instance;
  final ExpenseProvider expenses = ExpenseProvider(database: database);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ExpenseProvider>.value(value: expenses),
        ChangeNotifierProvider<AuthProvider>.value(
          value: AuthProvider(database, expenses),
        ),
        // Assistant RAG : parle au backend FastAPI.
        ChangeNotifierProvider<ChatProvider>(
          // Moteur local (chiffres, budget) + assistant en ligne optionnel.
          create: (_) =>
              ChatProvider(apiService: ChatApiService(), expenses: expenses),
        ),
      ],
      child: const SmartExpenseApp(),
    ),
  );
}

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
