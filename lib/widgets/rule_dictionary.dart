import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/categories.dart';
import '../data/expense_settings.dart';
import '../models/category_rule.dart';
import 'expense_icon.dart';
import 'settings_ui.dart';

class RuleDictionary extends StatefulWidget {
  const RuleDictionary({super.key, required this.settings});
  final ExpenseSettings settings;

  @override
  State<RuleDictionary> createState() => _RuleDictionaryState();
}

class _RuleDictionaryState extends State<RuleDictionary> {
  final scroll = ScrollController();
  ExpenseSettings get data => widget.settings;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void _added() {
    setState(() {});
    showSettingsMessage(context, 'Règle enregistrée.');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
    });
  }

  Future<void> _edit(int index) async {
    FocusScope.of(context).unfocus();
    final saved = await settingsDialog<bool>(
      context,
      (dialog) => _RuleForm(
        settings: data,
        index: index,
        onSaved: () => Navigator.pop(dialog, true),
      ),
    );
    if (saved != true || !mounted) return;
    setState(() {});
    showSettingsMessage(context, 'Règle enregistrée.');
  }

  Future<void> _delete(int index) async {
    FocusScope.of(context).unfocus();
    final keyword = data.rules[index].keyword;
    final confirmed = await settingsDialog<bool>(
      context,
      (dialog) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Supprimer cette règle ?', style: sectionTitle),
          const SizedBox(height: 10),
          Text(
            'La règle « $keyword » sera retirée. Les dépenses existantes restent inchangées.',
            style: uiText(12, color: muted, height: 1.7),
          ),
          const SizedBox(height: 19),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 9,
            runSpacing: 8,
            children: [
              SettingsButton(
                'Annuler',
                small: true,
                onPressed: () => Navigator.pop(dialog),
              ),
              SettingsButton(
                'Supprimer',
                small: true,
                danger: true,
                onPressed: () => Navigator.pop(dialog, true),
              ),
            ],
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => data.deleteRule(index));
    showSettingsMessage(context, 'Règle supprimée.');
  }

  Widget _action(String label, ExpenseGlyph icon, VoidCallback action) =>
      IconButton(
        tooltip: label,
        onPressed: action,
        visualDensity: VisualDensity.standard,
        constraints: const BoxConstraints.tightFor(width: 38, height: 48),
        padding: const EdgeInsets.only(left: 8),
        icon: ExpenseIcon(icon, color: ink, size: 15),
      );

  Widget _row(CategoryRule rule, int index) => Container(
    constraints: const BoxConstraints(minHeight: 50),
    child: Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              rule.keyword,
              style: uiText(11, weight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 100),
          child: Text(rule.category, style: uiText(10, color: muted)),
        ),
        _action(
          'Modifier la règle ${rule.keyword}',
          ExpenseGlyph.edit,
          () => _edit(index),
        ),
        _action(
          'Supprimer la règle ${rule.keyword}',
          ExpenseGlyph.trash,
          () => _delete(index),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final rules = data.rules;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Dictionnaire de catégories', style: sectionTitle),
            ),
            const SizedBox(width: 8),
            Text(
              '${rules.length} ${rules.length == 1 ? 'règle' : 'règles'}',
              style: uiText(10, color: muted),
            ),
          ],
        ),
        const SizedBox(height: 13),
        SettingsPanel(
          children: [
            Text(
              'Une description, un mot-clé, une catégorie. La règle la plus spécifique l’emporte.',
              style: hintStyle,
            ),
            const SizedBox(height: 15),
            _RuleForm(settings: data, onSaved: _added),
            const SizedBox(height: 14),
            if (rules.isEmpty)
              Text(
                'Aucune règle enregistrée.',
                style: hintStyle,
                textAlign: TextAlign.center,
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: math.min(
                    295,
                    MediaQuery.sizeOf(context).height * .5,
                  ),
                ),
                child: ListView.separated(
                  key: const Key('rules'),
                  controller: scroll,
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: rules.length,
                  itemBuilder: (_, i) => _row(rules[i], i),
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, thickness: 1, color: line),
                ),
              ),
            const SizedBox(height: 13),
            Text(
              'Une règle modifiée ne reclasse pas les dépenses enregistrées. '
              'Tes corrections manuelles sont conservées.',
              style: hintStyle,
            ),
          ],
        ),
      ],
    );
  }
}

class _RuleForm extends StatefulWidget {
  const _RuleForm({required this.settings, required this.onSaved, this.index});
  final ExpenseSettings settings;
  final int? index;
  final VoidCallback onSaved;

  @override
  State<_RuleForm> createState() => _RuleFormState();
}

class _RuleFormState extends State<_RuleForm> {
  bool get editing => widget.index != null;
  CategoryRule? get initial =>
      editing ? widget.settings.rules[widget.index!] : null;
  late final keyword = TextEditingController(text: initial?.keyword);
  late String category = initial?.category ?? 'Études';
  String? error;

  @override
  void dispose() {
    keyword.dispose();
    super.dispose();
  }

  void _save() {
    final message = widget.settings.validateRule(
      keyword.text,
      index: widget.index,
    );
    if (message != null) {
      setState(() => error = message);
      return;
    }
    widget.settings.saveRule(keyword.text, category, index: widget.index);
    if (!editing) {
      setState(() {
        error = null;
        keyword.clear();
        category = 'Études';
      });
    }
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final input = FieldLabel(
      'Mot-clé',
      SettingsInput(
        key: Key(editing ? 'edit-keyword' : 'keyword'),
        controller: keyword,
        hint: 'Ex. fournitures',
        autofocus: editing,
        onSubmit: _save,
      ),
    );
    final select = FieldLabel(
      'Catégorie',
      Container(
        constraints: const BoxConstraints(minHeight: 44),
        decoration: BoxDecoration(
          border: Border.all(color: fieldLine),
          borderRadius: fieldRadius,
        ),
        padding: const EdgeInsets.only(left: 14, right: 2),
        alignment: Alignment.center,
        child: DropdownButton<String>(
          key: Key(editing ? 'edit-category' : 'category'),
          value: category,
          isExpanded: true,
          isDense: true,
          selectedItemBuilder: (_) => [
            for (final name in kCategories)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
          ],
          underline: const SizedBox.shrink(),
          style: fieldStyle,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: ink,
            size: 18,
          ),
          dropdownColor: Colors.white,
          borderRadius: fieldRadius,
          items: [
            for (final name in kCategories)
              DropdownMenuItem(
                value: name,
                child: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (value) {
            if (value != null) setState(() => category = value);
          },
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (editing) ...[
          Text('Modifier une règle', style: sectionTitle),
          const SizedBox(height: 13),
        ],
        LayoutBuilder(
          builder: (context, box) {
            if (editing ||
                box.maxWidth < MediaQuery.textScalerOf(context).scale(240)) {
              return Column(
                children: [input, const SizedBox(height: 13), select],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: input),
                const SizedBox(width: 10),
                Expanded(child: select),
              ],
            );
          },
        ),
        SettingsError(error),
        SizedBox(height: editing ? 19 : 10),
        if (editing)
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 9,
            runSpacing: 8,
            children: [
              SettingsButton(
                'Annuler',
                small: true,
                onPressed: () => Navigator.pop(context),
              ),
              SettingsButton(
                'Enregistrer',
                small: true,
                primary: true,
                onPressed: _save,
              ),
            ],
          )
        else
          SettingsButton(
            'Ajouter la règle',
            small: true,
            onPressed: _save,
            icon: const ExpenseIcon(ExpenseGlyph.plus, color: ink, size: 17),
          ),
      ],
    );
  }
}
