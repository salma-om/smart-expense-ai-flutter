import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/expense.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _db;

  Future<Database> get database async => _db ??= await _open();

  // Date au format yyyy-MM-dd (comparaison de texte fiable)
  String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'smartexpense.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('CREATE TABLE expenses ('
            'id INTEGER PRIMARY KEY AUTOINCREMENT, '
            'description TEXT NOT NULL, amount_mad REAL NOT NULL, '
            'date TEXT NOT NULL, category TEXT NOT NULL)');

        // Données de démonstration
        final examples = [
          ['Taxi', 25.0, '2026-12-01', 'Transport'],
          ['Bus vers ENIAD', 6.0, '2026-12-02', 'Transport'],
          ['Café', 12.0, '2026-12-05', 'Alimentation'],
          ['Livre Machine Learning', 180.0, '2026-12-04', 'Études'],
        ];
        for (final e in examples) {
          await db.insert('expenses', {
            'description': e[0],
            'amount_mad': e[1],
            'date': e[2],
            'category': e[3],
          });
        }
      },
    );
  }

  Future<List<Expense>> getExpenses({
    String search = '',
    String? category,
    DateTime? from,
    DateTime? to,
    bool newestFirst = true,
  }) async {
    final db = await database;
    final where = <String>[];
    final args = <Object?>[];

    if (search.trim().isNotEmpty) {
      where.add('description LIKE ?');
      args.add('%${search.trim()}%');
    }
    if (category != null) {
      where.add('category = ?');
      args.add(category);
    }
    if (from != null) {
      where.add('date >= ?');
      args.add(_day(from));
    }
    if (to != null) {
      where.add('date <= ?');
      args.add(_day(to));
    }

    final rows = await db.query(
      'expenses',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'date ${newestFirst ? 'DESC' : 'ASC'}, id DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<int> insertExpense(Expense e) async {
    final db = await database;
    return db.insert('expenses', e.toMap());
  }

  Future<void> deleteExpense(int id) async {
    final db = await database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }
}