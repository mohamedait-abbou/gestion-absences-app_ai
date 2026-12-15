import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/app_state.dart';
import '../models/models.dart';

class Chargement extends StatelessWidget {
  final String? message;
  const Chargement({super.key, this.message});
  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(),
          if (message != null) ...[const SizedBox(height: 12), Text(message!)],
        ]),
      );
}

class MessageVide extends StatelessWidget {
  final String texte;
  final IconData icon;
  const MessageVide(this.texte, {super.key, this.icon = Icons.inbox_outlined});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 48, color: Colors.grey),
            const SizedBox(height: 8),
            Text(texte, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
          ]),
        ),
      );
}

class ErreurTexte extends StatelessWidget {
  final String message;
  const ErreurTexte(this.message, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(message, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      );
}

Future<void> confirmer(BuildContext context, {required String titre, required String message, required VoidCallback onOk}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(titre),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Confirmer')),
      ],
    ),
  );
  if (ok == true) onOk();
}

AppBar appBarAvecDeconnexion(BuildContext context, String titre, {List<Widget> actions = const []}) {
  final app = context.read<AppState>();
  final user = app.session;
  return AppBar(
    title: Text(titre),
    actions: [
      ...actions,
      if (user != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Center(child: Text(roleLabel(user.role), style: const TextStyle(fontSize: 12))),
        ),
      IconButton(
        tooltip: 'Changer le mot de passe',
        icon: const Icon(Icons.lock_outline),
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChangerMotDePasseScreen())),
      ),
      IconButton(
        tooltip: 'Déconnexion',
        icon: const Icon(Icons.logout),
        onPressed: () async {
          await context.read<AppState>().logout();
        },
      ),
    ],
  );
}

String dateFr(String iso) {
  if (iso.isEmpty) return '';
  final p = iso.split('-');
  if (p.length != 3) return iso;
  return '${p[2]}/${p[1]}/${p[0]}';
}

String fmtDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class ChangerMotDePasseScreen extends StatefulWidget {
  const ChangerMotDePasseScreen({super.key});
  @override
  State<ChangerMotDePasseScreen> createState() => _ChangerMotDePasseScreenState();
}

class _ChangerMotDePasseScreenState extends State<ChangerMotDePasseScreen> {
  final _ancien = TextEditingController();
  final _nouveau = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  String? _erreur;
  String? _info;

  @override
  void dispose() {
    _ancien.dispose();
    _nouveau.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() { _erreur = null; _info = null; });
    if (_nouveau.text.length < 6) { setState(() => _erreur = 'Le nouveau mot de passe doit contenir au moins 6 caractères.'); return; }
    if (_nouveau.text != _confirm.text) { setState(() => _erreur = 'La confirmation ne correspond pas.'); return; }
    setState(() => _loading = true);
    try {
      await context.read<AppState>().auth.changerMotDePasse(_ancien.text, _nouveau.text);
      setState(() { _info = 'Mot de passe modifié.'; _ancien.clear(); _nouveau.clear(); _confirm.clear(); });
    } catch (e) {
      setState(() => _erreur = 'Erreur : $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Changer le mot de passe')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _ancien, obscureText: true, decoration: const InputDecoration(labelText: 'Ancien mot de passe')),
          const SizedBox(height: 12),
          TextField(controller: _nouveau, obscureText: true, decoration: const InputDecoration(labelText: 'Nouveau mot de passe')),
          const SizedBox(height: 12),
          TextField(controller: _confirm, obscureText: true, decoration: const InputDecoration(labelText: 'Confirmer le nouveau mot de passe')),
          const SizedBox(height: 12),
          if (_erreur != null) ErreurTexte(_erreur!),
          if (_info != null) Text(_info!, style: const TextStyle(color: Colors.green)),
          const SizedBox(height: 12),
          FilledButton(onPressed: _loading ? null : _submit, child: _loading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Enregistrer')),
        ],
      ),
    );
  }
}
