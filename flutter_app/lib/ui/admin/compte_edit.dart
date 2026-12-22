import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../common.dart';
import 'visage_screen.dart';

class CompteEditScreen extends StatefulWidget {
  final AppUser? user;
  const CompteEditScreen({super.key, this.user});
  @override
  State<CompteEditScreen> createState() => _CompteEditScreenState();
}

class _CompteEditScreenState extends State<CompteEditScreen> {
  final _nom = TextEditingController();
  final _prenom = TextEditingController();
  final _email = TextEditingController();
  final _mdp = TextEditingController();
  Role _role = Role.etudiant;
  String? _groupeId;
  bool _saving = false;
  bool _obscur = true;
  String? _erreur;

  bool get _isNew => widget.user == null;

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    if (u != null) {
      _nom.text = u.nom;
      _prenom.text = u.prenom;
      _email.text = u.email;
      _role = u.role;
      _groupeId = u.groupeId;
    }
  }

  @override
  void dispose() {
    _nom.dispose();
    _prenom.dispose();
    _email.dispose();
    _mdp.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final nom = _nom.text.trim();
    final prenom = _prenom.text.trim();
    final email = _email.text.trim();
    if (nom.isEmpty || prenom.isEmpty || email.isEmpty) {
      setState(() => _erreur = 'Nom, prénom et email sont obligatoires.');
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _erreur = 'Adresse email invalide.');
      return;
    }
    if (_isNew && _mdp.text.length < 6) {
      setState(() => _erreur = 'Mot de passe initial : 6 caractères minimum.');
      return;
    }
    if (_role == Role.etudiant &&
        (_groupeId == null || _groupeId!.isEmpty)) {
      setState(() => _erreur = 'Un étudiant doit appartenir à un groupe.');
      return;
    }
    setState(() {
      _saving = true;
      _erreur = null;
    });
    final app = context.read<AppState>();
    try {
      if (_isNew) {
        final uid = await app.users.creer(
          nom: nom,
          prenom: prenom,
          email: email,
          motDePasse: _mdp.text,
          role: _role,
          groupeId: _role == Role.etudiant ? _groupeId : null,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Compte créé.')));
        if (_role == Role.etudiant) {
          // proposer d'enregistrer le visage
          final go = await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: const Text('Enregistrer le visage ?'),
              content: const Text(
                'Vous pouvez maintenant enregistrer le visage de l\'étudiant pour la reconnaissance faciale.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: const Text('Plus tard'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text('Oui'),
                ),
              ],
            ),
          );
          if (go == true && mounted) {
            final u = await app.users.getById(uid);
            if (u != null && mounted) {
              await Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => EnregistrementVisageScreen(user: u),
                ),
              );
              return;
            }
          }
        }
        if (mounted) Navigator.pop(context);
      } else {
        await app.users.modifier(
          id: widget.user!.id,
          nom: nom,
          prenom: prenom,
          email: email,
          role: _role,
          groupeId: _role == Role.etudiant ? _groupeId : null,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Compte modifié.')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) setState(() => _erreur = 'Erreur : $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'Nouveau compte' : 'Modifier le compte'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  PastilleIcone(
                    _isNew
                        ? Icons.person_add_alt_1_rounded
                        : Icons.manage_accounts_rounded,
                    taille: 46,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isNew ? 'Créer un utilisateur' : 'Informations',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Les identifiants sont créés par l\'administrateur.',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _prenom,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Prénom',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _nom,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(labelText: 'Nom'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_isNew) ...[
                    TextField(
                      controller: _mdp,
                      obscureText: _obscur,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: 'Mot de passe initial',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          tooltip: _obscur ? 'Afficher' : 'Masquer',
                          icon: Icon(
                            _obscur
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () => setState(() => _obscur = !_obscur),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  DropdownButtonFormField<Role>(
                    value: _role,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Rôle',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    items: Role.values
                        .map(
                          (r) => DropdownMenuItem(
                            value: r,
                            child: Text(roleLabel(r)),
                          ),
                        )
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _role = v ?? Role.etudiant),
                  ),
                  if (_role == Role.etudiant) ...[
                    const SizedBox(height: 12),
                    StreamBuilder<List<Groupe>>(
                      stream: app.referentiel.observerGroupes(),
                      builder: (context, snap) {
                        final groupes = snap.data ?? const <Groupe>[];
                        return DropdownButtonFormField<String?>(
                          value: _groupeId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Groupe',
                            prefixIcon: Icon(Icons.class_outlined),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('— Sélectionner —'),
                            ),
                            ...groupes.map(
                              (g) => DropdownMenuItem(
                                value: g.id,
                                child: Text(g.nom),
                              ),
                            ),
                          ],
                          onChanged: (v) => setState(() => _groupeId = v),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_erreur != null) ...[
            const SizedBox(height: 12),
            ErreurTexte(_erreur!),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_rounded),
            label: Text(_saving ? 'Enregistrement…' : 'Enregistrer'),
          ),
        ],
      ),
    );
  }
}
