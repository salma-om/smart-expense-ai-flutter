
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:mes_depenses_lib/main.dart';
import 'package:mes_depenses_lib/providers/expense_provider.dart';

void main() {
  testWidgets('SmartExpense AI app launches', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ExpenseProvider(),
        child: const SmartExpenseApp(),
      ),
    );

    await tester.pump();

    expect(find.byType(SmartExpenseApp), findsOneWidget);
  });
}
