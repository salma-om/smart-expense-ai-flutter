import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smartexpense_dashboard/models/category_budget.dart';
import 'package:smartexpense_dashboard/models/expense.dart';
import 'package:smartexpense_dashboard/providers/expense_provider.dart';
import 'package:smartexpense_dashboard/screens/dashboard_screen.dart';
import 'package:smartexpense_dashboard/providers/chat_provider.dart';
import 'package:smartexpense_dashboard/screens/chatbot/chatbot_screen.dart';
import 'package:smartexpense_dashboard/screens/settings_screen.dart';
import 'package:smartexpense_dashboard/screens/statistics_screen.dart';
import 'package:smartexpense_dashboard/theme/app_theme.dart';

import 'chat_test_helpers.dart';

/// Alertes de dépassement par catégorie sur l'accueil, dans Statistiques
/// et dans Paramètres. Données de démonstration uniquement.
void main() {
  final DateTime now = DateTime.now();
  final String month = ExpenseProvider.monthKeyOf(now);

  void useTallSurface(WidgetTester tester) {
    tester.view.physicalSize = const Size(1290, 4560);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget wrap(ExpenseProvider provider, Widget home) =>
      ChangeNotifierProvider<ExpenseProvider>.value(
        value: provider,
        child: MaterialApp(theme: AppTheme.light(), home: home),
      );

  Future<ExpenseProvider> demo({bool withLimits = true}) async {
    final ExpenseProvider provider = ExpenseProvider()
      ..add(
        Expense(
          description: 'Taxi',
          amountMad: 350,
          date: DateTime(now.year, now.month, 1),
          category: 'Transport',
        ),
      )
      ..add(
        Expense(
          description: 'Courses',
          amountMad: 100,
          date: DateTime(now.year, now.month, 1),
          category: 'Alimentation',
        ),
      );
    if (withLimits) {
      await provider.saveCategoryBudgets(month, <CategoryBudget>[
        CategoryBudget(month: month, category: 'Transport', limitMad: 300),
        CategoryBudget(month: month, category: 'Alimentation', limitMad: 700),
      ]);
    }
    return provider;
  }

  testWidgets('accueil : bandeau et repères de limite', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    await tester.pumpWidget(wrap(await demo(), const DashboardScreen()));

    expect(find.byKey(const Key('category-limits-alert')), findsOneWidget);
    expect(find.text('Limite dépassée : Transport'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('limit-Transport')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('limit-Alimentation')),
      findsOneWidget,
    );
  });

  testWidgets('accueil sans limites : affichage inchangé', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    await tester.pumpWidget(
      wrap(await demo(withLimits: false), const DashboardScreen()),
    );
    expect(find.byKey(const Key('category-limits-alert')), findsNothing);
    expect(find.byKey(const ValueKey<String>('limit-Transport')), findsNothing);
  });

  testWidgets('Statistiques : bandeau et badge par catégorie', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    await tester.pumpWidget(wrap(await demo(), const StatisticsScreen()));
    expect(find.byKey(const Key('category-limits-alert')), findsOneWidget);
    expect(
      find.textContaining('Limite dépassée de 50,00 MAD'),
      findsOneWidget,
    );
    expect(find.textContaining('14 % utilisés'), findsOneWidget);
  });

  testWidgets('Paramètres : liste des limites, suppression confirmée', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider provider = await demo();
    // Dans l'application, le Scaffold vient du shell.
    await tester.pumpWidget(
      wrap(provider, const Scaffold(body: SettingsScreen())),
    );

    expect(find.byKey(const Key('category-limits-panel')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('limits-delete')));
    await tester.tap(find.byKey(const Key('limits-delete')));
    await tester.pumpAndSettle();
    // « Garder » : rien n'est supprimé.
    await tester.tap(find.text('Garder'));
    await tester.pumpAndSettle();
    expect(provider.categoryBudgetsFor(month).length, 2);

    await tester.tap(find.byKey(const Key('limits-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('limits-delete-confirm')));
    await tester.pumpAndSettle();
    expect(provider.categoryBudgetsFor(month), isEmpty);
    expect(find.byKey(const Key('category-limits-panel')), findsNothing);
  });

  testWidgets('parcours : répartition validée -> alerte sur l\'accueil', (
    WidgetTester tester,
  ) async {
    useTallSurface(tester);
    final ExpenseProvider provider = await demo(withLimits: false);
    await tester.pumpWidget(wrap(provider, const DashboardScreen()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('category-limits-alert')), findsNothing);

    await tester.pumpWidget(
      chatApp(
        provider,
        ChatProvider(apiService: FakeChatApi(), expenses: provider),
        const ChatbotScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('chat-input')),
      'J\'ai un budget de 1000 MAD',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('chat-send')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plan-confirm')));
    await tester.pumpAndSettle();

    // Transport : 15 % de 1000 = 150 MAD de limite, 350 MAD dépensés.
    expect(provider.categoryBudgetsFor(month)['Transport'], 150);
    await tester.pumpWidget(wrap(provider, const DashboardScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Limite dépassée : Transport'), findsOneWidget);
  });
}
