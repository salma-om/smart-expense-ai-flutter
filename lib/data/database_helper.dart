import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/category_budget.dart';
import '../models/expense.dart';


class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _db;

  /// Nom du fichier de base, dans le dossier privé de l'application.
  static const String _fileName = 'smart_expense.db';

  /// Itérations du hachage des mots de passe.
  static const int _iterations = 10000;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final String path = join(await getDatabasesPath(), _fileName);
    return openDatabase(
      path,
      // Version 2 (chatbot) : table category_budgets.
      // Version 2 (IA) : table user_categories. Les deux branches avaient
      // choisi « 2 » : la version 3 crée les deux tables (IF NOT EXISTS),
      // quelle que soit la version 2 déjà installée.
      version: 3,
      // Clés étrangères : actives à chaque ouverture (pas seulement à la 1re).
      onConfigure: (Database db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (Database db, int version) async {
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT NOT NULL COLLATE NOCASE UNIQUE,
            password_hash TEXT NOT NULL,
            salt TEXT NOT NULL,
            created_at TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            description TEXT NOT NULL,
            amount_mad REAL NOT NULL,
            date TEXT NOT NULL,
            category TEXT NOT NULL,
            FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
          )''');
        await db.execute('''
          CREATE TABLE budgets (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            month INTEGER NOT NULL,
            year INTEGER NOT NULL,
            amount_mad REAL NOT NULL,
            UNIQUE (user_id, month, year),
            FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
          )''');
        // Une seule ligne possible : l'utilisateur connecté.
        await db.execute('''
          CREATE TABLE user_session (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            user_id INTEGER NOT NULL,
            FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
          )''');
        await _createCategoryBudgets(db);
        await _createUserCategories(db);
      },
      // Base existante : on AJOUTE seulement les tables manquantes.
      onUpgrade: (Database db, int oldVersion, int newVersion) async {
        if (oldVersion < 3) {
          await _createCategoryBudgets(db);
          await _createUserCategories(db);
        }
      },
    );
  }

  /// Catégories personnalisées (ex. « Animaux » suggérée par l'IA puis
  /// confirmée par l'utilisateur). Les 14 catégories de base restent fixes.
  static Future<void> _createUserCategories(Database db) => db.execute('''
        CREATE TABLE IF NOT EXISTS user_categories (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER NOT NULL,
          name TEXT NOT NULL COLLATE NOCASE,
          created_at TEXT NOT NULL,
          UNIQUE (user_id, name),
          FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
        )''');

  // ---------------------------------------------------------------------------
  // Catégories personnalisées
  // ---------------------------------------------------------------------------

  Future<List<String>> userCategoriesOf(int userId) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      'user_categories',
      columns: <String>['name'],
      where: 'user_id = ?',
      whereArgs: <Object>[userId],
      orderBy: 'id',
    );
    return <String>[for (final Map<String, Object?> r in rows) r['name']! as String];
  }

  Future<void> insertUserCategory(int userId, String name) async {
    final Database db = await database;
    await db.insert(
      'user_categories',
      <String, Object>{
        'user_id': userId,
        'name': name,
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Limites par catégorie : une seule par (utilisateur, mois, année,
  /// catégorie).
  static Future<void> _createCategoryBudgets(Database db) => db.execute('''
          CREATE TABLE IF NOT EXISTS category_budgets (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            month INTEGER NOT NULL,
            year INTEGER NOT NULL,
            category TEXT NOT NULL,
            limit_mad REAL NOT NULL,
            UNIQUE (user_id, month, year, category),
            FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
          )''');

  // ---------------------------------------------------------------------------
  // Utilisateurs et authentification
  // ---------------------------------------------------------------------------

  /// Crée un compte. Le mot de passe n'est jamais stocké : on garde
  /// uniquement son empreinte PBKDF2 et le sel utilisé. Retourne l'id.
  Future<int> createUser({
    required String name,
    required String email,
    required String password,
  }) async {
    final Database db = await database;
    final String salt = _newSalt();
    return db.insert('users', <String, Object>{
      'name': name.trim(),
      'email': email.trim(),
      'password_hash': _hashPassword(password, salt),
      'salt': salt,
      'created_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.abort);
  }

  /// Vrai si l'email est déjà pris (colonne UNIQUE, insensible à la casse).
  Future<bool> emailExists(String email) async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'users',
      columns: <String>['id'],
      where: 'email = ?',
      whereArgs: <Object>[email.trim()],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Vérifie email + mot de passe. Retourne la ligne utilisateur, ou null.
  /// La comparaison des empreintes se fait en temps constant.
  Future<Map<String, dynamic>?> authenticate(
    String email,
    String password,
  ) async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: <Object>[email.trim()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final Map<String, dynamic> user = rows.first;
    final String hash = _hashPassword(password, user['salt'] as String);
    if (!_constantTimeEquals(hash, user['password_hash'] as String)) {
      return null;
    }
    return user;
  }

  /// L'utilisateur [id] 
  Future<Map<String, dynamic>?> userById(int id) async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'users',
      columns: <String>['id', 'name', 'email'],
      where: 'id = ?',
      whereArgs: <Object>[id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  // ---------------------------------------------------------------------------
  // Session (conservée dans le fichier privé de l'application)
  // ---------------------------------------------------------------------------

  /// Enregistre l'utilisateur connecté
  Future<void> saveSession(int userId) async {
    final Database db = await database;
    await db.transaction((Transaction txn) async {
      await txn.delete('user_session');
      await txn.insert('user_session', <String, Object>{
        'id': 1,
        'user_id': userId,
      });
    });
  }

  /// Id de l'utilisateur connecté, ou null si aucune session.
  Future<int?> currentUserId() async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'user_session',
      columns: <String>['user_id'],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['user_id'] as int;
  }

  /// Ferme la session (les données restent en base).
  Future<void> clearSession() async {
    final Database db = await database;
    await db.delete('user_session');
  }

  // ---------------------------------------------------------------------------
  // Dépenses — TOUTES les requêtes filtrent par utilisateur
  // ---------------------------------------------------------------------------

  /// Dépenses de [userId], de la plus récente à la plus ancienne.
  Future<List<Expense>> expensesOf(int userId) async {
    final Database db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'expenses',
      where: 'user_id = ?',
      whereArgs: <Object>[userId],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  /// Prochain identifiant libre : la table est partagée entre utilisateurs,
  /// les ids en mémoire doivent donc suivre ceux de la base.
  Future<int> nextExpenseId() async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.rawQuery(
      'SELECT COALESCE(MAX(id), 0) + 1 AS next_id FROM expenses',
    );
    return (rows.first['next_id'] as int?) ?? 1;
  }

  Future<void> insertExpense(int userId, Expense expense) async {
    final Database db = await database;
    await db.insert(
      'expenses',
      <String, Object?>{...expense.toMap(), 'user_id': userId},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Met à jour UNIQUEMENT une dépense appartenant à [userId].
  Future<void> updateExpense(int userId, Expense expense) async {
    final Database db = await database;
    final Map<String, Object?> row = expense.toMap()..remove('id');
    await db.update(
      'expenses',
      row,
      where: 'id = ? AND user_id = ?',
      whereArgs: <Object?>[expense.id, userId],
    );
  }

  /// Supprime UNIQUEMENT une dépense appartenant à [userId].
  Future<void> deleteExpense(int userId, int id) async {
    final Database db = await database;
    await db.delete(
      'expenses',
      where: 'id = ? AND user_id = ?',
      whereArgs: <Object>[id, userId],
    );
  }

  // ---------------------------------------------------------------------------
  // Budgets (un seul par utilisateur, mois et année)
  // ---------------------------------------------------------------------------

  /// Budgets de [userId] : lignes {month, year, amount_mad}.
  Future<List<Map<String, dynamic>>> budgetsOf(int userId) async {
    final Database db = await database;
    return db.query(
      'budgets',
      columns: <String>['month', 'year', 'amount_mad'],
      where: 'user_id = ?',
      whereArgs: <Object>[userId],
      orderBy: 'year, month',
    );
  }

  /// Enregistre le budget du mois en remplaçant l'éventuel doublon
  /// (contrainte UNIQUE (user_id, month, year)).
  Future<void> saveBudget(
    int userId,
    int month,
    int year,
    double amount,
  ) async {
    final Database db = await database;
    await db.transaction((Transaction txn) async {
      await txn.delete(
        'budgets',
        where: 'user_id = ? AND month = ? AND year = ?',
        whereArgs: <Object>[userId, month, year],
      );
      await txn.insert('budgets', <String, Object>{
        'user_id': userId,
        'month': month,
        'year': year,
        'amount_mad': amount,
      });
    });
  }

  Future<void> deleteBudget(int userId, int month, int year) async {
    final Database db = await database;
    await db.delete(
      'budgets',
      where: 'user_id = ? AND month = ? AND year = ?',
      whereArgs: <Object>[userId, month, year],
    );
  }

  // ---------------------------------------------------------------------------
  // Limites par catégorie (planification du budget, après confirmation)
  // ---------------------------------------------------------------------------

  /// Limites de [userId] : lignes {month, year, category, limit_mad}.
  Future<List<Map<String, dynamic>>> categoryBudgetsOf(int userId) async {
    final Database db = await database;
    return db.query(
      'category_budgets',
      columns: <String>['month', 'year', 'category', 'limit_mad'],
      where: 'user_id = ?',
      whereArgs: <Object>[userId],
      orderBy: 'year, month, category',
    );
  }

  /// Remplace TOUTES les limites du mois par [budgets], en une transaction
  /// (soit tout est enregistré, soit rien).
  Future<void> saveCategoryBudgets(
    int userId,
    int month,
    int year,
    List<CategoryBudget> budgets,
  ) async {
    final Database db = await database;
    await db.transaction((Transaction txn) async {
      await txn.delete(
        'category_budgets',
        where: 'user_id = ? AND month = ? AND year = ?',
        whereArgs: <Object>[userId, month, year],
      );
      for (final CategoryBudget b in budgets) {
        await txn.insert('category_budgets', <String, Object>{
          'user_id': userId,
          'month': month,
          'year': year,
          'category': b.category,
          'limit_mad': b.limitMad,
        });
      }
    });
  }

  /// Supprime les limites du mois.
  Future<void> deleteCategoryBudgets(int userId, int month, int year) async {
    final Database db = await database;
    await db.delete(
      'category_budgets',
      where: 'user_id = ? AND month = ? AND year = ?',
      whereArgs: <Object>[userId, month, year],
    );
  }

  // ---------------------------------------------------------------------------
  // Mots de passe : PBKDF2-HMAC-SHA256 avec sel (jamais en clair)
  // ---------------------------------------------------------------------------

  /// Sel aléatoire de 16 octets, en hexadécimal.
  static String _newSalt() {
    final Random random = Random.secure();
    return List<int>.generate(16, (_) => random.nextInt(256))
        .map((int b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  /// PBKDF2-HMAC-SHA256 ([_iterations] tours) -> empreinte hexadécimale.
  static String _hashPassword(String password, String saltHex) {
    final Hmac hmac = Hmac(sha256, utf8.encode(password));
    final List<int> salt = _fromHex(saltHex);
    // Premier bloc : PRF(mot de passe, sel || 0x00000001).
    List<int> u = hmac.convert(<int>[...salt, 0, 0, 0, 1]).bytes;
    final List<int> result = List<int>.from(u);
    for (int i = 1; i < _iterations; i++) {
      u = hmac.convert(u).bytes;
      for (int j = 0; j < result.length; j++) {
        result[j] ^= u[j];
      }
    }
    return _toHex(result);
  }

  /// Comparaison en temps constant (évite les attaques par timing).
  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  static String _toHex(List<int> bytes) =>
      bytes.map((int b) => b.toRadixString(16).padLeft(2, '0')).join();

  static List<int> _fromHex(String hex) => <int>[
        for (int i = 0; i < hex.length; i += 2)
          int.parse(hex.substring(i, i + 2), radix: 16),
      ];
}
