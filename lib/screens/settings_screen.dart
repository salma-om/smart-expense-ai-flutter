import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/expense_provider.dart';
import '../widgets/assistant_settings_panel.dart';
import '../widgets/budget_panel.dart';
import '../widgets/category_limits_panel.dart';
import '../widgets/expense_icon.dart';
import '../widgets/rule_dictionary.dart';
import '../widgets/settings_ui.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.scrollController});

  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final settings = provider.settings;
    final month = provider.selectedMonth;
    final margin = MediaQuery.sizeOf(context).width <= 350 ? 16.0 : 22.0;
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            key: ObjectKey(settings),
            controller: scrollController,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(margin, 18, margin, 38),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Paramètres',
                    style: uiText(
                      27,
                      weight: FontWeight.bold,
                      height: 1.2,
                      spacing: -1,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Ton budget et tes règles de catégorisation.',
                  style: uiText(12, color: muted),
                ),
                const SizedBox(height: 23),
                BudgetPanel(
                  key: ValueKey(month),
                  month: month,
                  budget: provider.hasBudget(month)
                      ? provider.budgetFor(month)
                      : null,
                ),
                // Limites par catégorie (Assistant) : rien si aucune limite.
                CategoryLimitsPanel(month: month),
                // Assistant en ligne (Gemini) : désactivé par défaut.
                const AssistantSettingsPanel(),
                const SizedBox(height: 26),
                RuleDictionary(settings: settings),
                const SizedBox(height: 18),
                CustomPaint(
                  painter: _DottedOutline(),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const ExpenseIcon(
                          ExpenseGlyph.shield,
                          size: 17,
                          color: muted,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'Les budgets sont enregistrés sur cet appareil pour ton compte. '
                            'Les règles personnalisées sont réinitialisées à la déconnexion ou au redémarrage.',
                            style: uiText(10, color: muted, height: 1.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: ExpenseIcon(
                        ExpenseGlyph.info,
                        size: 14,
                        color: muted,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Les règles que tu ajoutes ou modifies passent avant l’IA locale. Sans modèle IA installé, les règles servent de suggestion par mots-clés (simulation locale).',
                        style: uiText(10, color: muted, height: 1.6),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DottedOutline extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(.5),
          const Radius.circular(12),
        ),
      );
    final paint = Paint()
      ..color = const Color(0xffd3dce9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final edge = path.computeMetrics().first;
    for (var d = 0.0; d < edge.length; d += 6) {
      canvas.drawPath(edge.extractPath(d, d + 3), paint);
    }
  }

  @override
  bool shouldRepaint(_DottedOutline oldDelegate) => false;
}
