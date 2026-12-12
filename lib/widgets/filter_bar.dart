import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/categories.dart';
import '../providers/expense_provider.dart';

class FilterBar extends StatefulWidget {
  const FilterBar({super.key});

  @override
  State<FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends State<FilterBar> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';

  OutlineInputBorder get _border => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: Color(0xFFD6DCF0)),
  );

  // Style commun à tous les champs (blanc, coins arrondis)
  InputDecoration _decoration({String? hint, Widget? prefix, Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: prefix,
      suffixIcon: suffix,
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: _border,
      enabledBorder: _border,
      focusedBorder: _border,
    );
  }

  // Un titre au-dessus d'un champ
  Widget _labeled(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }

  // Liste déroulante générique
  Widget _dropdown<T>(
    T value,
    List<DropdownMenuItem<T>> items,
    ValueChanged<T?> onChanged,
  ) {
    return InputDecorator(
      decoration: _decoration(),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          isDense: true,
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  // Champ date (Du / Au)
  Widget _dateField(
    String label,
    DateTime? value,
    ValueChanged<DateTime?> onPicked,
  ) {
    return _labeled(
      label,
      InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: value ?? DateTime.now(),
            firstDate: DateTime(2020),
            lastDate: DateTime(2100),
          );
          if (picked != null) onPicked(picked);
        },
        child: InputDecorator(
          decoration: _decoration(),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value == null ? 'jj/mm/aaaa' : _fmt(value),
                  style: TextStyle(
                    color: value == null ? Colors.black45 : Colors.black87,
                  ),
                ),
              ),
              const Icon(Icons.calendar_today, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ExpenseProvider>();

    return Column(
      children: [
        // Recherche par description
        TextField(
          controller: _controller,
          onChanged: (v) {
            p.setSearch(v);
            setState(() {});
          },
          decoration: _decoration(
            hint: 'Rechercher une description',
            prefix: const Icon(Icons.search),
            suffix: _controller.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _controller.clear();
                      p.setSearch('');
                      setState(() {});
                    },
                  ),
          ),
        ),
        const SizedBox(height: 14),

        // Catégorie + Tri par date
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _labeled(
                'Catégorie',
                _dropdown<String?>(p.category, <DropdownMenuItem<String?>>[
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Toutes les catégories'),
                  ),
                  for (final c in kCategories)
                    DropdownMenuItem<String?>(value: c, child: Text(c)),
                ], p.setCategory),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _labeled(
                'Tri par date',
                _dropdown<bool>(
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
                  (v) {
                    if (v != null) p.setNewestFirst(v);
                  },
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Du + Au
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _dateField('Du', p.from, p.setFrom)),
            const SizedBox(width: 12),
            Expanded(child: _dateField('Au', p.to, p.setTo)),
          ],
        ),

        // Effacer les filtres (visible seulement si un filtre est actif)
        if (p.hasFilters)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () {
                _controller.clear();
                p.resetFilters();
              },
              child: const Text('Effacer les filtres'),
            ),
          ),
      ],
    );
  }
}
