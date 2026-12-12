import 'package:flutter/material.dart';

import '../../providers/expense_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/dashboard_helpers.dart';

/// Sélecteur de période : flèches, dialogue mois + année, retour au mois actuel.
class MonthSelector extends StatelessWidget {
  final String monthKey; // période affichée, « 2026-12 »
  final ValueChanged<String> onChanged; // nouvelle clé choisie

  const MonthSelector({
    super.key,
    required this.monthKey,
    required this.onChanged,
  });

  String get _currentKey => ExpenseProvider.monthKeyOf(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final bool isCurrent = monthKey == _currentKey;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: <Widget>[
              _arrow(
                key: const Key('previous-month'),
                icon: Icons.chevron_left_rounded,
                tooltip: 'Mois précédent',
                onTap: () =>
                    onChanged(DashboardHelpers.previousMonthKey(monthKey)),
              ),
              Expanded(
                child: Tooltip(
                  message: 'Choisir un mois et une année',
                  child: InkWell(
                    key: const Key('month-selector'),
                    onTap: () => _pick(context),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Text(
                            'Période sélectionnée',
                            style: TextStyle(
                              fontSize: 9.5,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  DashboardHelpers.monthLabel(monthKey),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.expand_more_rounded,
                                size: 16,
                                color: AppColors.muted,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Flèche « suivant » : ouvre aussi les mois FUTURS.
              _arrow(
                key: const Key('next-month'),
                icon: Icons.chevron_right_rounded,
                tooltip: 'Mois suivant',
                onTap: _next,
              ),
            ],
          ),
        ),
        if (!isCurrent)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const Key('current-month'),
              onPressed: () => onChanged(_currentKey),
              icon: const Icon(Icons.today_rounded, size: 15),
              label: const Text('Revenir au mois actuel'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.blue,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Bouton flèche arrondi.
  Widget _arrow({
    required Key key,
    required IconData icon,
    required String tooltip,
    VoidCallback? onTap,
  }) {
    return IconButton(
      key: key,
      onPressed: onTap,
      icon: Icon(icon, size: 20),
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.ink,
        disabledForegroundColor: const Color(0xFFB9C2D0),
        side: const BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        minimumSize: const Size(38, 38),
        padding: EdgeInsets.zero,
      ),
    );
  }

  void _next() {
    onChanged(DashboardHelpers.nextMonthKey(monthKey));
  }

  /// Ouvre le dialogue année + mois.
  static Future<String?> pickMonth(BuildContext context, String monthKey) {
    return showDialog<String>(
      context: context,
      builder: (_) => _MonthPickerDialog(
        monthKey: monthKey,
        currentKey: ExpenseProvider.monthKeyOf(DateTime.now()),
      ),
    );
  }

  Future<void> _pick(BuildContext context) async {
    final String? picked = await pickMonth(context, monthKey);
    if (picked != null && picked != monthKey) onChanged(picked);
  }
}


class _MonthPickerDialog extends StatefulWidget {
  final String monthKey;
  final String currentKey;

  const _MonthPickerDialog({required this.monthKey, required this.currentKey});

  @override
  State<_MonthPickerDialog> createState() => _MonthPickerDialogState();
}

class _MonthPickerDialogState extends State<_MonthPickerDialog> {
  /// Bornes des années navigables (mêmes limites que les sélecteurs de date).
  static const int _minYear = 2000;
  static const int _maxYear = 2100;

  late int _year = int.parse(widget.monthKey.split('-').first);

  int get _currentYear => int.parse(widget.currentKey.split('-').first);

  /// Clé « aaaa-MM » d'un mois de l'année affichée.
  String _keyOf(int month) => '$_year-${month.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final int selectedMonth = int.parse(widget.monthKey.split('-')[1]);
    final int selectedYear = int.parse(widget.monthKey.split('-').first);

    return AlertDialog(
      scrollable: true,
      title: const Text('Choisir une période'),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // Changement d'année (2000 <-> 2100).
            Row(
              children: <Widget>[
                IconButton(
                  onPressed: _year <= _minYear
                      ? null
                      : () => setState(() => _year--),
                  icon: const Icon(Icons.chevron_left_rounded),
                  tooltip: 'Année précédente',
                ),
                Expanded(
                  child: Text(
                    '$_year',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _year >= _maxYear
                      ? null
                      : () => setState(() => _year++),
                  icon: const Icon(Icons.chevron_right_rounded),
                  tooltip: 'Année suivante',
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Les douze mois.
            for (int start = 1; start <= 10; start += 3)
              Row(
                children: [
                  for (int month = start; month < start + 3; month++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: _monthButton(
                          month: month,
                          isCurrent: _keyOf(month) == widget.currentKey &&
                              _year == _currentYear,
                          selected: month == selectedMonth && _year == selectedYear,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
      ],
    );
  }

  /// Une case de la grille des douze mois (tous toujours actifs).
  Widget _monthButton({
    required int month,
    required bool isCurrent,
    required bool selected,
  }) {
    return TextButton(
      key: ValueKey<String>('month-$month'),
      onPressed: () => Navigator.of(context).pop(_keyOf(month)),
      style: TextButton.styleFrom(
        backgroundColor: selected ? AppColors.blue : Colors.transparent,
        foregroundColor: selected ? Colors.white : AppColors.ink,
        padding: EdgeInsets.zero,
        textStyle: const TextStyle(fontSize: 11.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: isCurrent ? AppColors.blue.withAlpha(70) : AppColors.line,
          ),
        ),
      ),
      child: Text(DashboardHelpers.shortMonthName(month)),
    );
  }
}
