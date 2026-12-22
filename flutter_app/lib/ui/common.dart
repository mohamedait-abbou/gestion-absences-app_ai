import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/app_state.dart';

/// Couleurs sémantiques adaptées au thème clair / sombre.
Color couleurSucces(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF4ADE80)
    : const Color(0xFF15803D);

Color couleurAlerte(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFFFBBF24)
    : const Color(0xFFB45309);

class Chargement extends StatelessWidget {
  final String? message;
  const Chargement({super.key, this.message});
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 36,
          height: 36,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
        if (message != null) ...[
          const SizedBox(height: 14),
          Text(
            message!,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    ),
  );
}

class MessageVide extends StatelessWidget {
  final String texte;
  final IconData icon;
  final String? sousTitre;
  const MessageVide(
    this.texte, {
    super.key,
    this.icon = Icons.inbox_outlined,
    this.sousTitre,
  });
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.55),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: scheme.primary),
            ),
            const SizedBox(height: 16),
            Text(
              texte,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: scheme.onSurface,
              ),
            ),
            if (sousTitre != null) ...[
              const SizedBox(height: 6),
              Text(
                sousTitre!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ErreurTexte extends StatelessWidget {
  final String message;
  const ErreurTexte(this.message, {super.key});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.errorContainer.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: 20, color: scheme.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: scheme.onErrorContainer, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

/// Icône dans un carré arrondi teinté, réutilisée dans les listes et en-têtes.
class PastilleIcone extends StatelessWidget {
  final IconData icon;
  final Color? couleur;
  final double taille;
  const PastilleIcone(this.icon, {super.key, this.couleur, this.taille = 44});

  @override
  Widget build(BuildContext context) {
    final c = couleur ?? Theme.of(context).colorScheme.primary;
    return Container(
      width: taille,
      height: taille,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(taille * 0.32),
      ),
      child: Icon(icon, color: c, size: taille * 0.5),
    );
  }
}

/// Petit badge coloré (statut, mode, compteur).
class ChipStatut extends StatelessWidget {
  final String label;
  final Color couleur;
  final IconData? icone;
  const ChipStatut(
    this.label, {
    super.key,
    required this.couleur,
    this.icone,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[
            Icon(icone, size: 14, color: couleur),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: couleur,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Encadré d'information / conseil.
class CarteInfo extends StatelessWidget {
  final String texte;
  final IconData icon;
  final Color? couleur;
  const CarteInfo(
    this.texte, {
    super.key,
    this.icon = Icons.info_outline_rounded,
    this.couleur,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = couleur ?? scheme.primary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: c),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texte,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.35,
                color: scheme.onSurface.withValues(alpha: 0.85),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SectionTitre extends StatelessWidget {
  final String titre;
  final IconData? icone;
  final Widget? trailing;
  const SectionTitre(this.titre, {super.key, this.icone, this.trailing});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        if (icone != null) ...[
          Icon(icone, size: 19, color: scheme.primary),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            titre,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: 16,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

Future<void> confirmer(
  BuildContext context, {
  required String titre,
  required String message,
  required VoidCallback onOk,
  bool destructif = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(titre),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          style: destructif
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(c).colorScheme.error,
                  foregroundColor: Theme.of(c).colorScheme.onError,
                )
              : null,
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Confirmer'),
        ),
      ],
    ),
  );
  if (ok == true) onOk();
}

AppBar appBarAvecDeconnexion(
  BuildContext context,
  String titre, {
  List<Widget> actions = const [],
  String? sousTitre,
}) {
  final scheme = Theme.of(context).colorScheme;
  return AppBar(
    toolbarHeight: sousTitre == null ? 60 : 68,
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(titre, maxLines: 1, overflow: TextOverflow.ellipsis),
        if (sousTitre != null)
          Text(
            sousTitre,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: scheme.onSurfaceVariant,
            ),
          ),
      ],
    ),
    actions: [
      ...actions,
      IconButton(
        tooltip: 'Changer le mot de passe',
        icon: const Icon(Icons.lock_outline_rounded),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ChangerMotDePasseScreen()),
        ),
      ),
      IconButton(
        tooltip: 'Déconnexion',
        icon: const Icon(Icons.logout_rounded),
        onPressed: () async {
          await context.read<AppState>().logout();
        },
      ),
      const SizedBox(width: 4),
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
  State<ChangerMotDePasseScreen> createState() =>
      _ChangerMotDePasseScreenState();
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
    setState(() {
      _erreur = null;
      _info = null;
    });
    if (_nouveau.text.length < 6) {
      setState(
        () => _erreur =
            'Le nouveau mot de passe doit contenir au moins 6 caractères.',
      );
      return;
    }
    if (_nouveau.text != _confirm.text) {
      setState(() => _erreur = 'La confirmation ne correspond pas.');
      return;
    }
    setState(() => _loading = true);
    try {
      await context.read<AppState>().auth.changerMotDePasse(
        _ancien.text,
        _nouveau.text,
      );
      setState(() {
        _info = 'Mot de passe modifié.';
        _ancien.clear();
        _nouveau.clear();
        _confirm.clear();
      });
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
          const CarteInfo(
            'Choisissez un mot de passe d\'au moins 6 caractères, difficile à deviner.',
            icon: Icons.shield_outlined,
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _ancien,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Ancien mot de passe',
                      prefixIcon: Icon(Icons.lock_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nouveau,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Nouveau mot de passe',
                      prefixIcon: Icon(Icons.password_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _confirm,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Confirmer le nouveau mot de passe',
                      prefixIcon: Icon(Icons.verified_user_outlined),
                    ),
                  ),
                  if (_erreur != null) ...[
                    const SizedBox(height: 12),
                    ErreurTexte(_erreur!),
                  ],
                  if (_info != null) ...[
                    const SizedBox(height: 12),
                    CarteInfo(
                      _info!,
                      icon: Icons.check_circle_outline_rounded,
                      couleur: couleurSucces(context),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Enregistrer'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
