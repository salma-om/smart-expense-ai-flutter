import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/expense_settings.dart';
import '../providers/expense_provider.dart';
import '../utils/dashboard_helpers.dart';
import 'dashboard/month_selector.dart';
import 'expense_icon.dart';
import 'settings_ui.dart';

class BudgetPanel extends StatefulWidget {
  const BudgetPanel({super.key, required this.month, required this.budget});
  final String month;
  final double? budget;

  @override
  State<BudgetPanel> createState() => _BudgetPanelState();
}

class _BudgetPanelState extends State<BudgetPanel> {
  late final amount = TextEditingController(text: _budgetText());
  String? error;
  bool saving = false;

  String _budgetText() {
    final value = widget.budget;
    if (value == null) return '';
    return value
        .toStringAsFixed(value == value.truncate() ? 0 : 2)
        .replaceFirst('.', ',');
  }

  @override
  void didUpdateWidget(BudgetPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.budget != widget.budget) amount.text = _budgetText();
  }

  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  Future<void> _selectMonth() async {
    FocusScope.of(context).unfocus();
    final choice = await MonthSelector.pickMonth(context, widget.month);
    if (!mounted || choice == null) return;
    context.read<ExpenseProvider>().selectMonth(choice);
  }

  Future<void> _save() async {
    if (saving) return;
    final value = ExpenseSettings.parseBudget(amount.text);
    if (value == null) {
      setState(
        () => error = 'Saisis un montant positif jusqu’à 10 000 000 MAD, avec deux décimales maximum.',
      );
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await context.read<ExpenseProvider>().setBudget(widget.month, value);
      if (mounted) showSettingsMessage(context, 'Budget mensuel enregistré.');
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Enregistrement impossible. Réessaie.');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => SettingsPanel(
    children: [
      Row(
        children: [
          const ExpenseIcon(ExpenseGlyph.wallet, size: 19, color: blue),
          const SizedBox(width: 10),
          Expanded(child: Text('Budget mensuel', style: sectionTitle)),
        ],
      ),
      const SizedBox(height: 19),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: [
          Text('Mois sélectionné', style: uiText(12, weight: FontWeight.w600)),
          OutlinedButton(
            key: const Key('month'),
            onPressed: saving ? null : _selectMonth,
            style: OutlinedButton.styleFrom(
              foregroundColor: ink,
              side: const BorderSide(color: fieldLine),
              minimumSize: const Size(130, 38),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.standard,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    DashboardHelpers.monthLabel(widget.month),
                    style: fieldStyle,
                  ),
                ),
                const SizedBox(width: 7),
                const ExpenseIcon(ExpenseGlyph.calendar, size: 13, color: ink),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 15),
      FieldLabel(
        'Limite en MAD',
        SettingsInput(
          key: const Key('budget'),
          controller: amount,
          hint: 'Ex. 1800',
          amount: true,
          enabled: !saving,
          onSubmit: _save,
        ),
      ),
      SettingsError(error),
      const SizedBox(height: 14),
      SettingsButton(
        saving ? 'Enregistrement…' : 'Enregistrer le budget',
        primary: true,
        onPressed: saving ? null : _save,
      ),
    ],
  );
}
