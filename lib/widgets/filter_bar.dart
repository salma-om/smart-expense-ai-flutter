import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/categories.dart';
import '../providers/expense_provider.dart';
import '../theme/app_theme.dart';


class FilterBar extends StatefulWidget {
  const FilterBar({super.key});

  @override
  State<FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends State<FilterBar> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';

  /// Bordure commune à tous les champs (fine, gris bleuté).
  OutlineInputBorder _border(BuildContext context, [Color? color]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color ?? context.colors.line),
    );
  }

  /// Style commun aux champs (blanc, coins arrondis).
  InputDecoration _decoration(
    BuildContext context, {
    String? hint,
    Widget? prefix,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 12, color: context.colors.muted),
      prefixIcon: prefix,
      suffixIcon: suffix,
      isDense: true,
      filled: true,
      fillColor: context.colors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: _border(context),
      enabledBorder: _border(context),
      focusedBorder: _border(context, const Color(0xFF7E9CFF)),
    );
  }

  /// Libellé au-dessus d'un champ.
  Widget _labeled(BuildContext context, String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: context.colors.ink,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }

  /// Liste déroulante générique.
  Widget _dropdown<T>(
    BuildContext context,
    T value,
    List<DropdownMenuItem<T>> items,
    ValueChanged<T?> onChanged,
  ) {
    return InputDecorator(
      decoration: _decoration(context),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          isDense: true,
          style: TextStyle(fontSize: 12, color: context.colors.ink),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  /// Champ date (Du / Au).
  Widget _dateField(
    BuildContext context,
    String label,
    DateTime? value,
    ValueChanged<DateTime?> onPicked,
  ) {
    return _labeled(
      context,
      label,
      InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final DateTime? picked = await showDatePicker(
            context: context,
            initialDate: value ?? DateTime.now(),
            firstDate: DateTime(2020),
            lastDate: DateTime(2100),
          );
          if (picked != null) onPicked(picked);
        },
        child: InputDecorator(
          decoration: _decoration(context),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  value == null ? 'jj/mm/aaaa' : _fmt(value),
                  style: TextStyle(
                    fontSize: 12,
                    color: value == null
                        ? context.colors.muted
                        : context.colors.ink,
                  ),
                ),
              ),
              Icon(
                Icons.calendar_month_rounded,
                size: 18,
                color: context.colors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ExpenseProvider p = context.watch<ExpenseProvider>();

    return Column(
      children: <Widget>[
        // Recherche par description.
        TextField(
          controller: _controller,
          onChanged: (String v) {
            p.setSearch(v);
            setState(() {});
          },
          decoration: _decoration(
            context,
            hint: 'Rechercher une description',
            prefix: Icon(
              Icons.search_rounded,
              size: 18,
              color: context.colors.muted,
            ),
            suffix: _controller.text.isEmpty
                ? null
                : IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: context.colors.muted,
                    ),
                    onPressed: () {
                      _controller.clear();
                      p.setSearch('');
                      setState(() {});
                    },
                  ),
          ),
        ),
        const SizedBox(height: 12),

        // Catégorie + tri par date.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: _labeled(
                context,
                'Catégorie',
                _dropdown<String?>(
                  context,
                  p.category,
                  <DropdownMenuItem<String?>>[
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Toutes les catégories'),
                    ),
                    for (final String c in kCategories)
                      DropdownMenuItem<String?>(value: c, child: Text(c)),
                  ],
                  p.setCategory,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _labeled(
                context,
                'Tri par date',
                _dropdown<bool>(
                  context,
                  p.newestFirst,
                  const <DropdownMenuItem<bool>>[
                    DropdownMenuItem<bool>(
                      value: true,
                      child: Text('Plus récentes'),
                    ),
                    DropdownMenuItem<bool>(
                      value: false,
                      child: Text('Plus anciennes'),
                    ),
                  ],
                  (bool? v) {
                    if (v != null) p.setNewestFirst(v);
                  },
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Du + Au.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: _dateField(context, 'Du', p.from, p.setFrom)),
            const SizedBox(width: 10),
            Expanded(child: _dateField(context, 'Au', p.to, p.setTo)),
          ],
        ),

        // Effacer les filtres (visible seulement si un filtre est actif).
        if (p.hasFilters)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () {
                _controller.clear();
                p.resetFilters();
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 8),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: context.colors.blue,
                textStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Effacer les filtres'),
            ),
          ),
      ],
    );
  }
}
