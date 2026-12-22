import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../models/resultat_appel.dart';
import '../common.dart';
import 'appel_vocal_screen.dart';
import 'video_appel_screen.dart';

class AppelScreen extends StatefulWidget {
  final Seance seance;
  const AppelScreen({super.key, required this.seance});
  @override
  State<AppelScreen> createState() => _AppelScreenState();
}

class _AppelScreenState extends State<AppelScreen> {
  bool _loading = true;
  String? _erreur;
  List<AppUser> _etudiants = [];
  final Set<String> _absents = {};
  bool _saving = false;
  bool _initialisedFromResult = false;
  bool _modeVocal = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.read<AppState>();
    try {
      final users = await app.users.observerTous().first;
      final etus =
          users
              .where(
                (u) =>
                    u.role == Role.etudiant &&
                    u.groupeId == widget.seance.groupeId,
              )
              .toList()
            ..sort((a, b) => a.nomComplet.compareTo(b.nomComplet));
      // Précharger absences existantes de la séance
      final abs = await app.absences
          .observerPourSeance(widget.seance.id, profId: widget.seance.profId)
          .first;
      if (!mounted) return;
      _absents
        ..clear()
        ..addAll(abs.map((a) => a.etudiantId));
      setState(() {
        _etudiants = etus;
        _loading = false;
      });
      _appliquerResultatIaSiPresent();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = '$e';
        _loading = false;
      });
    }
  }

  void _appliquerResultatIaSiPresent() {
    final app = context.read<AppState>();
    final res = app.resultatAppelEnAttente;
    if (res == null ||
        res.seanceId != widget.seance.id ||
        _initialisedFromResult) {
      return;
    }
    setState(() {
      _absents
        ..clear()
        ..addAll(res.absents);
      _initialisedFromResult = true;
      _modeVocal = false;
    });
    // On garde le résultat (pour afficher les inconnus) jusqu'à validation.
  }

  Future<void> _valider({required ModeSaisie mode}) async {
    setState(() {
      _saving = true;
      _erreur = null;
    });
    final app = context.read<AppState>();
    try {
      final absentsUsers = _etudiants
          .where((e) => _absents.contains(e.id))
          .toList();
      await app.absences.enregistrerAppel(
        seance: widget.seance,
        absents: absentsUsers,
        mode: mode,
      );
      app.setResultatAppel(null);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Appel enregistré (${absentsUsers.length} absent(s)).'),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _erreur = 'Erreur: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _ouvrirVideo() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            VideoAppelScreen(seance: widget.seance, etudiants: _etudiants),
      ),
    );
    if (!mounted) return;
    // Une nouvelle analyse doit remplacer le résultat précédent (même séance).
    _initialisedFromResult = false;
    _appliquerResultatIaSiPresent();
    setState(() {}); // refresh inconnus
  }

  Future<void> _ouvrirVocal() async {
    final resultat = await Navigator.push<Set<String>>(
      context,
      MaterialPageRoute(
        builder: (_) => AppelVocalScreen(
          seance: widget.seance,
          etudiants: _etudiants,
          absentsInitiaux: _absents,
        ),
      ),
    );
    if (!mounted || resultat == null) return;
    setState(() {
      _absents
        ..clear()
        ..addAll(resultat);
      _modeVocal = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final res = app.resultatAppelEnAttente;
    final hasIaResult = res != null && res.seanceId == widget.seance.id;
    final presents = _etudiants.length - _absents.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Appel')),
      body: _loading
          ? const Chargement(message: 'Chargement des étudiants…')
          : _erreur != null && _etudiants.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ErreurTexte(_erreur!),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    children: [
                      _entete(
                        context,
                        presents: presents,
                        hasIaResult: hasIaResult,
                        res: res,
                      ),
                      const SizedBox(height: 14),
                      SectionTitre(
                        'Étudiants du groupe',
                        icone: Icons.people_alt_rounded,
                        trailing: Text(
                          '${_etudiants.length}',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(color: scheme.primary),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ..._etudiants.map((e) => _ligneEtudiant(
                        context,
                        e,
                        hasIaResult: hasIaResult,
                        res: res,
                      )),
                      if (hasIaResult && res.visagesInconnus.isNotEmpty)
                        _InconnusSection(
                          inconnus: res.visagesInconnus,
                          etudiants: _etudiants,
                          onAssocier: (visageId, etudiantId) {
                            // associer = marquer présent
                            setState(() {
                              _absents.remove(etudiantId);
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Visage associé : étudiant marqué présent.',
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
                _barreValidation(context, hasIaResult),
              ],
            ),
    );
  }

  Widget _entete(
    BuildContext context, {
    required int presents,
    required bool hasIaResult,
    required ResultatAppel? res,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final mode = hasIaResult
        ? 'IA · vidéo'
        : (_modeVocal ? 'Voix' : 'Manuel');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PastilleIcone(Icons.fact_check_rounded, taille: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.seance.matiereNom,
                        style: Theme.of(context).textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${widget.seance.groupeNom} · ${dateFr(widget.seance.date)} · ${widget.seance.creneau}',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.3,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Compteur(
                    label: 'Étudiants',
                    valeur: _etudiants.length,
                    couleur: scheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Compteur(
                    label: 'Présents',
                    valeur: presents,
                    couleur: couleurSucces(context),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Compteur(
                    label: 'Absents',
                    valeur: _absents.length,
                    couleur: scheme.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _ouvrirVideo,
                  icon: const Icon(Icons.videocam_rounded, size: 19),
                  label: const Text('Appel vidéo (IA)'),
                ),
                OutlinedButton.icon(
                  onPressed: _ouvrirVocal,
                  icon: const Icon(Icons.mic_rounded, size: 19),
                  label: const Text('Appel par voix'),
                ),
                TextButton.icon(
                  onPressed: () => setState(() => _absents.clear()),
                  icon: const Icon(Icons.done_all_rounded, size: 18),
                  label: const Text('Tout présent'),
                ),
              ],
            ),
            if (hasIaResult && res != null) ...[
              const SizedBox(height: 12),
              CarteInfo(
                'Résultat IA : ${res.presents.length} reconnu(s), ${res.absents.length} non reconnu(s), ${res.imagesAnalysees} images analysées.',
                icon: Icons.auto_awesome_rounded,
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.edit_note_rounded,
                  size: 15,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  'Mode de saisie : $mode',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _ligneEtudiant(
    BuildContext context,
    AppUser e, {
    required bool hasIaResult,
    required ResultatAppel? res,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final absent = _absents.contains(e.id);
    final reconnu =
        hasIaResult &&
        res != null &&
        res.presents.any((p) => p.etudiantId == e.id);
    final couleur = absent ? scheme.error : couleurSucces(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        color: absent
            ? scheme.errorContainer.withValues(alpha: 0.35)
            : scheme.surface,
        child: CheckboxListTile(
          value: absent,
          activeColor: scheme.error,
          checkColor: scheme.onError,
          onChanged: (v) => setState(() {
            if (v == true) {
              _absents.add(e.id);
            } else {
              _absents.remove(e.id);
            }
          }),
          title: Text(
            e.nomComplet.isEmpty ? e.email : e.nomComplet,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                ChipStatut(
                  absent ? 'Absent' : 'Présent',
                  couleur: couleur,
                  icone: absent
                      ? Icons.person_off_rounded
                      : Icons.person_rounded,
                ),
                if (reconnu)
                  ChipStatut(
                    'Reconnu IA',
                    couleur: scheme.primary,
                    icone: Icons.auto_awesome_rounded,
                  ),
                if (!e.visageEnregistre)
                  ChipStatut(
                    'Sans visage',
                    couleur: scheme.onSurfaceVariant,
                    icone: Icons.face_retouching_natural,
                  ),
              ],
            ),
          ),
          secondary: PastilleIcone(
            absent ? Icons.person_off_rounded : Icons.person_rounded,
            couleur: couleur,
            taille: 38,
          ),
          controlAffinity: ListTileControlAffinity.leading,
        ),
      ),
    );
  }

  Widget _barreValidation(BuildContext context, bool hasIaResult) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving
                  ? null
                  : () => _valider(
                      mode: hasIaResult
                          ? ModeSaisie.ia
                          : (_modeVocal
                                ? ModeSaisie.vocal
                                : ModeSaisie.manuel),
                    ),
              icon: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_circle_rounded),
              label: Text(
                _saving
                    ? 'Enregistrement…'
                    : 'Valider l\'appel (${_absents.length} absent(s))',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Compteur extends StatelessWidget {
  final String label;
  final int valeur;
  final Color couleur;
  const _Compteur({
    required this.label,
    required this.valeur,
    required this.couleur,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$valeur',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: couleur,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _InconnusSection extends StatelessWidget {
  final List<VisageInconnu> inconnus;
  final List<AppUser> etudiants;
  final void Function(String visageId, String etudiantId) onAssocier;
  const _InconnusSection({
    required this.inconnus,
    required this.etudiants,
    required this.onAssocier,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitre(
            'Visages non reconnus (${inconnus.length})',
            icone: Icons.help_outline_rounded,
          ),
          const SizedBox(height: 6),
          Text(
            'Vous pouvez associer un visage à un étudiant (correction manuelle).',
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          ...inconnus.map(
            (v) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          v.recadragePng,
                          width: 76,
                          height: 76,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Vu dans ${v.nbImages} image(s)',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              isDense: true,
                              decoration: const InputDecoration(
                                labelText: 'Associer à…',
                                isDense: true,
                              ),
                              items: etudiants
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e.id,
                                      child: Text(
                                        e.nomComplet.isEmpty
                                            ? e.email
                                            : e.nomComplet,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (id) {
                                if (id != null) onAssocier(v.id, id);
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
