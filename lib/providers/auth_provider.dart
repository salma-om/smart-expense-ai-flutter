import 'package:flutter/foundation.dart';

import '../data/database_helper.dart';
import 'expense_provider.dart';

enum AuthStatus {
  checking,
  signedOut,
  signedIn,
}

class AuthProvider extends ChangeNotifier {
  final DatabaseHelper _db;
  final ExpenseProvider _expenses;

  AuthProvider(this._db, this._expenses);

  AuthStatus status = AuthStatus.checking;
  int? userId;
  String userName = '';
  String userEmail = '';

  bool get isSignedIn => status == AuthStatus.signedIn;

  /// Restaure la session enregistrée au lancement de l'application.
  Future<void> init() async {
    try {
      final int? id = await _db.currentUserId();
      if (id != null) {
        final Map<String, dynamic>? user = await _db.userById(id);
        if (user != null) {
          await _openSession(user);
          return;
        }
        // Compte supprimé : on oublie la session orpheline.
        await _db.clearSession();
      }
    } catch (error) {
      debugPrint('Session illisible : $error');
    }
    status = AuthStatus.signedOut;
    notifyListeners();
  }

  /// Inscription : nom, email, mot de passe (haché avec sel).
  /// Retourne null si tout va bien, sinon le message d'erreur.
  Future<String?> register(String name, String email, String password) async {
    final String? problem = _validate(
      name: name,
      email: email,
      password: password,
      requireName: true,
    );
    if (problem != null) return problem;
    try {
      if (await _db.emailExists(email)) return 'Cet email est déjà utilisé.';
      final int id = await _db.createUser(
        name: name,
        email: email,
        password: password,
      );
      await _db.saveSession(id);
      final Map<String, dynamic>? user = await _db.userById(id);
      await _openSession(user!);
      return null;
    } catch (error) {
      debugPrint('Inscription impossible : $error');
      return 'Inscription impossible pour le moment.';
    }
  }

  /// Connexion : email + mot de passe. Retourne null si OK.
  Future<String?> login(String email, String password) async {
    final String? problem = _validate(
      email: email,
      password: password,
      requireName: false,
    );
    if (problem != null) return problem;
    try {
      final Map<String, dynamic>? user =
          await _db.authenticate(email, password);
      if (user == null) return 'Email ou mot de passe incorrect.';
      await _db.saveSession(user['id'] as int);
      await _openSession(user);
      return null;
    } catch (error) {
      debugPrint('Connexion impossible : $error');
      return 'Connexion impossible pour le moment.';
    }
  }

  /// Déconnexion : session fermée et MÉMOIRE VIDÉE (isolation stricte).
  Future<void> logout() async {
    try {
      await _db.clearSession();
    } catch (error) {
      debugPrint('Session non effacée : $error');
    }
    _expenses.clear();
    userId = null;
    userName = '';
    userEmail = '';
    status = AuthStatus.signedOut;
    notifyListeners();
  }

  /// Ouvre la session : charge SEULEMENT les données de cet utilisateur.
  Future<void> _openSession(Map<String, dynamic> user) async {
    userId = user['id'] as int;
    userName = user['name'] as String;
    userEmail = user['email'] as String;
    // Les dépenses de l'utilisateur précédent ont déjà été vidées.
    await _expenses.loadForUser(userId!);
    status = AuthStatus.signedIn;
    notifyListeners();
  }

  /// Contrôles de saisie (messages en français).
  String? _validate({
    String name = '',
    required String email,
    required String password,
    required bool requireName,
  }) {
    if (requireName && name.trim().isEmpty) {
      return 'Le nom est obligatoire.';
    }
    if (!RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$').hasMatch(email.trim())) {
      return 'Adresse email invalide.';
    }
    if (password.length < 6) return 'Mot de passe : 6 caractères minimum.';
    return null;
  }
}
