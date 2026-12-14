import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smartexpense_dashboard/models/expense.dart';
import 'package:smartexpense_dashboard/providers/expense_provider.dart';
import 'package:smartexpense_dashboard/screens/main_shell.dart';
import 'package:smartexpense_dashboard/theme/app_theme.dart';
import 'package:smartexpense_dashboard/utils/dashboard_helpers.dart';

/// Intégration Statistiques <-> Paramètres, dans l'application complète.
void main() {
  final DateTime now = DateTime.now();

  Future<void> launch(WidgetTester tester, ExpenseProvider provider) async {
    tester.view.physicalSize = const Size(1290, 4560);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ChangeNotifierProvider<ExpenseProvider>.value(
        value: provider,
        child: MaterialApp(theme: AppTheme.light(), home: const MainShell()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  final Finder statsTab = find.byKey(const ValueKey<String>('tab-Stats'));
  final Finder settingsTab = find.byKey(
    const ValueKey<String>('tab-Paramètres'),
  );

  testWidgets('le budget saisi dans Paramètres alimente la jauge', (
    WidgetTester tester,
  ) async {
    final ExpenseProvider provider = ExpenseProvider()
      ..add(
        Expense(
          description: 'Abonnement bus',
          amountMad: 120,
          date: DateTime(now.year, now.month, 1),
          category: 'Transport',
        ),
      );
    await launch(tester, provider);

    await press(tester, statsTab);
    expect(find.byKey(const Key('budget-undefined')), findsOneWidget);

    await press(tester, settingsTab);
    await tester.enterText(find.byKey(const Key('budget')), '100');
    await press(tester, find.text('Enregistrer le budget'));

    await press(tester, statsTab);
    expect(find.byKey(const Key('budget-gauge')), findsOneWidget);
    expect(find.byKey(const Key('budget-over')), findsOneWidget);
    expect(
      find.text('Budget dépassé de ${DashboardHelpers.formatMad(20)}'),
      findsOneWidget,
    );
  });

  testWidgets('« Budget non défini » ouvre l\'onglet Paramètres', (
    WidgetTester tester,
  ) async {
    await launch(tester, ExpenseProvider());
    await press(tester, statsTab);

    await press(
      tester,
      find.descendant(
        of: find.byKey(const Key('budget-undefined')),
        matching: find.byType(TextButton),
      ),
    );
    expect(find.text('Budget mensuel'), findsOneWidget);
  });
}
