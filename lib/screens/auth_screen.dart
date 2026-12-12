import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_top_bar.dart';

/// Page unique d'authentification : Connexion ⇄ Inscription.
/// Affichée tant qu'aucun utilisateur n'est connecté (le dashboard n'apparaît
/// qu'après la session : aucune donnée d'un autre compte ne peut s'afficher).
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

enum _Mode { login, register }

class _AuthScreenState extends State<AuthScreen> {
  _Mode _mode = _Mode.login;
  bool _busy = false;
  String? _error;
  // Message de confirmation (inscription réussie), affiché en vert.
  String? _notice;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool get _isLogin => _mode == _Mode.login;

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _notice = null;
      _busy = true;
    });
    final AuthProvider auth = context.read<AuthProvider>();
    final String? message = _isLogin
        ? await auth.login(_emailController.text, _passwordController.text)
        : await auth.register(
            _nameController.text,
            _emailController.text,
            _passwordController.text,
          );
    if (!mounted) return; // session ouverte : la page a changé.
    // Inscription réussie : retour à la connexion (l'email reste rempli,
    // le mot de passe est à ressaisir pour prouver le compte).
    if (!_isLogin && message == null) {
      setState(() {
        _busy = false;
        _mode = _Mode.login;
        _notice = 'Compte créé. Connecte-toi pour continuer.';
        _passwordController.clear();
      });
      return;
    }
    setState(() {
      _busy = false;
      _error = message;
    });
  }

  void _toggleMode() {
    setState(() {
      _mode = _isLogin ? _Mode.register : _Mode.login;
      _error = null;
      _notice = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(),
      body: SafeArea(
        // La barre du haut gère déjà la zone de statut.
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
              children: <Widget>[
                Text(
                  _isLogin ? 'Connexion' : 'Créer un compte',
                  style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1,
                    height: 1.2,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _isLogin
                      ? 'Heureux de te revoir. Accède à tes dépenses.'
                      : 'Un compte local pour séparer les données de '
                          'chaque utilisateur.',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const SizedBox(height: 18),

                // Carte blanche : les champs du formulaire.
                Container(
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (!_isLogin) ...<Widget>[
                        _label('Nom'),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: _input('Ex. Ghizlane'),
                        ),
                        const SizedBox(height: 17),
                      ],
                      _label('Email'),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        decoration: _input('Ex. ghizlane@gmail.com'),
                      ),
                      const SizedBox(height: 17),
                      _label('Mot de passe'),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _passwordController,
                        obscureText: true,
                        onSubmitted: (_) {
                          if (!_busy) _submit();
                        },
                        decoration: _input(
                          _isLogin ? '••••••' : '6 caractères minimum',
                        ),
                      ),
                      if (!_isLogin) ...<Widget>[
                        const SizedBox(height: 6),
                        const Text(
                          'Mot de passe haché avec sel, jamais stocké en clair.',
                          style: TextStyle(
                            fontSize: 10,
                            height: 1.6,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Message d'erreur (rouge) ou de confirmation (vert).
                if (_error != null || _notice != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _error ?? _notice!,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.6,
                        color: _error != null ? AppColors.red : AppColors.green,
                      ),
                    ),
                  ),
                const SizedBox(height: 18),

                // Bouton principal.
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _submit,
                    icon: _busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            _isLogin
                                ? Icons.login_rounded
                                : Icons.person_add_alt_1_rounded,
                            size: 18,
                          ),
                    label: Text(
                      _isLogin ? 'Se connecter' : 'Créer mon compte',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.blue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Bascule connexion / inscription.
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: _busy ? null : _toggleMode,
                    child: Text(
                      _isLogin
                          ? 'Pas encore de compte ? Créer un compte'
                          : 'Déjà un compte ? Se connecter',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.blue,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Note de bas de page.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 13,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Base locale smart_expense.db. Chaque compte ne voit '
                        'que ses propres dépenses et budgets.',
                        style: const TextStyle(
                          fontSize: 10,
                          height: 1.6,
                          color: AppColors.muted,
                        ),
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

  Widget _label(String text) => Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      );

  InputDecoration _input(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF8492A9)),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: _border(),
        enabledBorder: _border(),
        focusedBorder: _border(const Color(0xFF7E9CFF)),
      );

  OutlineInputBorder _border([Color color = const Color(0xFFDCE3F0)]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: color),
      );
}
