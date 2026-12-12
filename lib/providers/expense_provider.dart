import 'package:flutter/material.dart';

import '../data/database_helper.dart';
import '../models/expense.dart';

class ExpenseProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  List<Expense> _expenses = [];
  String _search = '';
  String? _category; // null = toutes les catégories
  DateTime? _from; // champ « Du »
  DateTime? _to; // champ « Au »
  bool _newestFirst = true;
  bool _loading = true;
  String? _error;

  List<Expense> get expenses => _expenses;
  String? get category => _category;
  DateTime? get from => _from;
  DateTime? get to => _to;
  bool get newestFirst => _newestFirst;
  bool get loading => _loading;
  String? get error => _error;
  bool get hasFilters =>
      _search.isNotEmpty || _category != null || _from != null || _to != null;

  double get total => _expenses.fold(0.0, (sum, e) => sum + e.amountMad);

  Future<void> load() async {
    try {
      DateTime? toEnd;
      if (_to != null) {
        // fin de journée pour inclure toute la dernière date
        toEnd = DateTime(_to!.year, _to!.month, _to!.day, 23, 59, 59);
      }
      _expenses = await _db.getExpenses(
        search: _search,
        category: _category,
        from: _from,
        to: toEnd,
        newestFirst: _newestFirst,
      );
      _error = null;
    } catch (e) {
      _error = e.toString();
    }
    _loading = false;
    notifyListeners();
  }

  void setSearch(String value) {
    _search = value;
    load();
  }

  void setCategory(String? value) {
    _category = value;
    load();
  }

  void setFrom(DateTime? value) {
    _from = value;
    load();
  }

  void setTo(DateTime? value) {
    _to = value;
    load();
  }

  void setNewestFirst(bool value) {
    _newestFirst = value;
    load();
  }

  void resetFilters() {
    _search = '';
    _category = null;
    _from = null;
    _to = null;
    _newestFirst = true;
    load();
  }

  Future<void> deleteExpense(int id) async {
    _expenses.removeWhere((e) => e.id == id);
    notifyListeners();
    await _db.deleteExpense(id);
  }
}
