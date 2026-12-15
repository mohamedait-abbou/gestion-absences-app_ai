import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/app_state.dart';
import '../common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _mdp = TextEditingController();
  bool _loading = false;
  String? _erreur;

  @override
  void dispose() { _email.dispose(); _mdp.dispose(); super.dispose(); }

  Future<void> _login() async {
    final email = _email.text.trim();
    final mdp = _mdp.text;
    if (email.isEmpty || mdp.isEmpty) { setState(() => _erreur = 'Veuillez saisir l\'email et le mot de passe.'); return; }
    setState(() { _loading = true; _erreur = null; });
    try {
      final user = await context.read<AppState>().auth.login(email, mdp);
      if (!mounted) return;
      context.read<AppState>().setSession(user);
    } catch (e) {
      setState(() => _erreur = _messageErreur(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _messageErreur(Object e) {
    final s = e.toString();
    if (s.contains('invalid-credential') || s.contains('wrong-password') || s.contains('user-not-found')) {
      return 'Email ou mot de passe incorrect.';
    }
    if (s.contains('network')) return 'Problème de connexion réseau.';
    if (s.contains('profil')) return "Ce compte n'a pas de profil. Contactez l'administrateur.";
    return 'Connexion impossible. Vérifiez vos identifiants.';
  }

  Future<void> _reset() async {
    final email = _email.text.trim();
    if (email.isEmpty) { setState(() => _erreur = 'Saisissez votre email pour recevoir le lien de réinitialisation.'); return; }
    try {
      await context.read<AppState>().auth.envoyerEmailReinitialisation(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Email de réinitialisation envoyé.')));
    } catch (e) {
      setState(() => _erreur = 'Impossible d\'envoyer l\'email : $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ListView(
              padding: const EdgeInsets.all(24),
              shrinkWrap: true,
              children: [
                const SizedBox(height: 32),
                Icon(Icons.school, size: 72, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 12),
                Text('Gestion des absences', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('Connectez-vous pour accéder à votre espace.', textAlign: TextAlign.center),
                const SizedBox(height: 28),
                TextField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined))),
                const SizedBox(height: 12),
                TextField(controller: _mdp, obscureText: true, decoration: const InputDecoration(labelText: 'Mot de passe', prefixIcon: Icon(Icons.lock_outline))),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(onPressed: _loading ? null : _reset, child: const Text('Mot de passe oublié ?')),
                ),
                if (_erreur != null) ErreurTexte(_erreur!),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _loading ? null : _login,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: _loading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Se connecter'),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Comptes démo : admin@ecole.ma / prof.java@ecole.ma / etudiant1@ecole.ma\nMot de passe : Test1234',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
