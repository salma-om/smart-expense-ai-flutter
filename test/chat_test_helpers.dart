import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:smartexpense_dashboard/providers/chat_provider.dart';
import 'package:smartexpense_dashboard/providers/expense_provider.dart';
import 'package:smartexpense_dashboard/services/chat_api_service.dart';
import 'package:smartexpense_dashboard/theme/app_theme.dart';

/// Faux backend RAG : enregistre les appels, ne contacte jamais internet.
class FakeChatApi implements ChatApiService {
  FakeChatApi({this.answer = 'Conseil de démonstration.', this.fail = false});

  final String answer;
  bool fail;
  final List<(String, Map<String, dynamic>?)> calls =
      <(String, Map<String, dynamic>?)>[];

  @override
  String get baseUrl => 'http://test';

  @override
  Future<Map<String, dynamic>> sendQuestion(
    String question, {
    Map<String, dynamic>? stats,
  }) async {
    calls.add((question, stats));
    if (fail) throw Exception('backend arrêté');
    return <String, dynamic>{'answer': answer, 'sources': <dynamic>[]};
  }
}

/// Application de test avec les deux providers.
Widget chatApp(ExpenseProvider expenses, ChatProvider chat, Widget home) =>
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ExpenseProvider>.value(value: expenses),
        ChangeNotifierProvider<ChatProvider>.value(value: chat),
      ],
      child: MaterialApp(theme: AppTheme.light(), home: home),
    );
