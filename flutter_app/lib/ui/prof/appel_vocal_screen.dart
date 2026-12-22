import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../voice/speech_service.dart';
import '../../voice/voice_matcher.dart';
import '../common.dart';

/// Appel par la voix : le professeur dicte un nom, l'application propose
/// l'étudiant correspondant, puis le professeur confirme ou corrige.
class AppelVocalScreen extends StatefulWidget {
  final Seance seance;
  final List<AppUser> etudiants;
  final Set<String> absentsInitiaux;

  const AppelVocalScreen({
    super.key,
    required this.seance,
    required this.etudiants,
    required this.absentsInitiaux,
  });

  @override
  State<AppelVocalScreen> createState() => _AppelVocalScreenState();
}

class _AppelVocalScreenState extends State<AppelVocalScreen> {
  final SpeechService _speech = SpeechService();
  late final Set<String> _absents;
  final List<_ActionVocale> _historique = [];

  bool _ecoute = false;
  bool _demarrage = false;
  String _texte = '';
  String? _erreur;
  VoiceResultat? _resultat;

  @override
  void initState() {
    super.initState();
    _absents = {...widget.absentsInitiaux};
  }

  @override
  void dispose() {
    _speech.annuler();
    super.dispose();
  }

  List<String> _motsCles() {
    final mots = <String>{};
    for (final etudiant in widget.etudiants) {
      final complet = etudiant.nomComplet;
      if (complet.isNotEmpty) mots.add(complet);
      if (etudiant.prenom.isNotEmpty) mots.add(etudiant.prenom);
      if (etudiant.nom.isNotEmpty) mots.add(etudiant.nom);
    }
    return mots.take(80).toList();
  }

  Future<void> _basculerEcoute() async {
    if (_demarrage) return;
    if (_ecoute) {
      await _speech.arreter();
      if (mounted) setState(() => _ecoute = false);
      return;
    }
    setState(() {
      _erreur = null;
      _texte = '';
      _resultat = null;
      _demarrage = true;
    });
    final pret = await _speech.ecouter(
      onTexte: (texte, estFinal) {
        if (!mounted) return;
        setState(() => _texte = texte);
        if (estFinal && texte.trim().isNotEmpty) _traiter(texte);
      },
      onErreur: (message) {
        if (!mounted) return;
        setState(() {
          _erreur = message;
          _ecoute = false;
          _demarrage = false;
        });
      },
      onStatut: (statut) {
        if (!mounted) return;
        if (statut == 'listening') {
          setState(() {
            _ecoute = true;
            _demarrage = false;
          });
        } else if (statut == 'notListening') {
          final texte = _texte.trim();
          setState(() {
            _ecoute = false;
            _demarrage = false;
          });
          // Certains téléphones renvoient un texte partiel sans résultat final :
          // on l'analyse dès que l'écoute s'arrête pour ne pas perdre la commande.
          if (texte.isNotEmpty && _resultat == null) _traiter(texte);
        }
      },
      motsCles: _motsCles(),
    );
    if (!mounted) return;
    setState(() {
      _demarrage = false;
      if (!pret) _ecoute = false;
    });
    final texteApres = _texte.trim();
    if (pret && !_ecoute && texteApres.isNotEmpty && _resultat == null) {
      _traiter(texteApres);
    }
  }

  void _traiter(String texte) {
    final resultat = VoiceMatcher.analyser(texte, widget.etudiants);
    setState(() {
      _resultat = resultat;
      // Le texte entendu est affiché dans la carte de suggestion.
      _texte = '';
      _ecoute = false;
      _demarrage = false;
      _erreur = null;
    });
  }

  void _confirmer() {
    final resultat = _resultat;
    final candidat = resultat?.meilleur;
    if (resultat == null || candidat == null) return;
    _appliquer(candidat.etudiant, resultat.absent ?? false, resultat.texte);
  }

  void _appliquer(AppUser etudiant, bool absent, String texte) {
    final avant = _absents.contains(etudiant.id);
    setState(() {
      if (absent) {
        _absents.add(etudiant.id);
      } else {
        _absents.remove(etudiant.id);
      }
      _historique.insert(
        0,
        _ActionVocale(
          etudiant: etudiant,
          absentAvant: avant,
          absentApres: absent,
          texte: texte,
        ),
      );
      _resultat = null;
      _texte = '';
      _erreur = null;
    });
  }

  void _annuler(_ActionVocale action) {
    setState(() {
      if (action.absentAvant) {
        _absents.add(action.etudiant.id);
      } else {
        _absents.remove(action.etudiant.id);
      }
      _historique.remove(action);
    });
  }

  Future<void> _choisir() async {
    final choisi = await showModalBottomSheet<AppUser>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Choisir l\'étudiant',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: widget.etudiants
                    .map(
                      (etudiant) => ListTile(
                        leading: CircleAvatar(
                          radius: 17,
                          child: Text(
                            (etudiant.prenom.isNotEmpty
                                    ? etudiant.prenom[0]
                                    : '?')
                                .toUpperCase(),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        title: Text(
                          etudiant.nomComplet.isEmpty
                              ? etudiant.email
                              : etudiant.nomComplet,
                        ),
                        onTap: () => Navigator.pop(context, etudiant),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choisi == null || !mounted) return;
    final resultat = _resultat;
    _appliquer(choisi, resultat?.absent ?? false, resultat?.texte ?? '');
  }

  void _ignorer() {
    setState(() {
      _resultat = null;
      _texte = '';
      _erreur = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final presents = widget.etudiants.length - _absents.length;
    return PopScope<Set<String>>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.pop(context, _absents);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Appel par voix')),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                children: [
                  _entete(presents),
                  const SizedBox(height: 12),
                  _carteMicro(),
                  if (_resultat != null) ...[
                    const SizedBox(height: 12),
                    _carteSuggestion(),
                  ],
                  if (_historique.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _carteHistorique(),
                  ],
                  const SizedBox(height: 12),
                  _listeEtudiants(),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.pop(context, _absents),
                    icon: const Icon(Icons.check_circle_rounded),
                    label: const Text('Terminer'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _entete(int presents) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PastilleIcone(Icons.mic_rounded, taille: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.seance.matiereNom} · ${widget.seance.groupeNom}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${dateFr(widget.seance.date)} · ${widget.seance.creneau}',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ChipStatut(
                        '$presents présent(s)',
                        couleur: couleurSucces(context),
                      ),
                      ChipStatut(
                        '${_absents.length} absent(s)',
                        couleur: scheme.error,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _carteMicro() {
    final scheme = Theme.of(context).colorScheme;
    final couleurMicro = _ecoute
        ? scheme.error
        : scheme.primary;
    final libelle = _demarrage
        ? 'Démarrage du micro…'
        : _ecoute
        ? 'J\'écoute… parlez maintenant'
        : 'Appuyez sur le micro et dites un nom';
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: _ecoute ? 132 : 118,
              height: _ecoute ? 132 : 118,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: couleurMicro.withValues(alpha: _ecoute ? 0.14 : 0.09),
                border: Border.all(
                  color: couleurMicro.withValues(alpha: _ecoute ? 0.45 : 0.2),
                  width: 2,
                ),
              ),
              alignment: Alignment.center,
              child: SizedBox(
                width: 88,
                height: 88,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    shape: const CircleBorder(),
                    padding: EdgeInsets.zero,
                    backgroundColor: couleurMicro,
                    foregroundColor: _ecoute
                        ? scheme.onError
                        : scheme.onPrimary,
                  ),
                  onPressed: _demarrage ? null : _basculerEcoute,
                  child: _demarrage
                      ? SizedBox(
                          width: 26,
                          height: 26,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: scheme.onPrimary,
                          ),
                        )
                      : Icon(_ecoute ? Icons.stop_rounded : Icons.mic_rounded, size: 38),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              libelle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: _ecoute ? scheme.error : scheme.onSurface,
              ),
            ),
            if (_texte.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '« $_texte »',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (_erreur != null) ...[
              const SizedBox(height: 10),
              ErreurTexte(_erreur!),
            ],
            const SizedBox(height: 12),
            Text(
              'Exemples : « Yassine Amrani », « absent Omar El Fassi ».',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _carteSuggestion() {
    final resultat = _resultat!;
    final meilleur = resultat.meilleur;
    final scheme = Theme.of(context).colorScheme;
    final absent = resultat.absent ?? false;
    final couleurStatut = absent ? scheme.error : couleurSucces(context);
    return Card(
      color: scheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.hearing_rounded,
                  size: 17,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Entendu : « ${resultat.texte} »',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (meilleur == null)
              const Text(
                'Aucun étudiant du groupe ne correspond. '
                'Choisissez-le manuellement.',
              )
            else ...[
              Row(
                children: [
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: couleurStatut.withValues(alpha: 0.14),
                    foregroundColor: couleurStatut,
                    child: Text(
                      (meilleur.etudiant.prenom.isNotEmpty
                              ? meilleur.etudiant.prenom[0]
                              : '?')
                          .toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meilleur.etudiant.nomComplet.isEmpty
                              ? meilleur.etudiant.email
                              : meilleur.etudiant.nomComplet,
                          style: Theme.of(context).textTheme.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Correspondance ${meilleur.pourcentage} %',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ChipStatut(
                    '${meilleur.pourcentage} %',
                    couleur: scheme.primary,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChipStatut(
                    resultat.absent == null
                        ? 'Présent (par défaut)'
                        : absent
                        ? 'Absent'
                        : 'Présent',
                    couleur: couleurStatut,
                    icone: absent
                        ? Icons.person_off_rounded
                        : Icons.person_rounded,
                  ),
                ],
              ),
              if (resultat.ambigu) ...[
                const SizedBox(height: 10),
                CarteInfo(
                  'Plusieurs étudiants se ressemblent : vérifiez avant de confirmer.',
                  icon: Icons.warning_amber_rounded,
                  couleur: couleurAlerte(context),
                ),
              ],
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: meilleur == null ? null : _confirmer,
                  icon: const Icon(Icons.check_rounded, size: 19),
                  label: const Text('Confirmer'),
                ),
                OutlinedButton.icon(
                  onPressed: _choisir,
                  icon: const Icon(Icons.person_search_rounded, size: 19),
                  label: const Text('Choisir'),
                ),
                TextButton(
                  onPressed: _ignorer,
                  child: const Text('Ignorer'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _carteHistorique() {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
            child: SectionTitre(
              'Dernières actions vocales',
              icone: Icons.history_rounded,
              trailing: ChipStatut(
                '${_historique.length}',
                couleur: scheme.primary,
              ),
            ),
          ),
          ..._historique.take(5).map(
            (action) => ListTile(
              dense: true,
              leading: Icon(
                action.absentApres
                    ? Icons.person_off_rounded
                    : Icons.person_rounded,
                color: action.absentApres
                    ? scheme.error
                    : couleurSucces(context),
                size: 22,
              ),
              title: Text(
                action.etudiant.nomComplet,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${action.absentApres ? 'Absent' : 'Présent'} · '
                '« ${action.texte} »',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: IconButton(
                tooltip: 'Annuler',
                icon: const Icon(Icons.undo_rounded),
                onPressed: () => _annuler(action),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _listeEtudiants() {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
            child: SectionTitre(
              'Étudiants du groupe',
              icone: Icons.people_alt_rounded,
              trailing: Text(
                '${widget.etudiants.length}',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: scheme.primary,
                ),
              ),
            ),
          ),
          ...widget.etudiants.map((etudiant) {
            final absent = _absents.contains(etudiant.id);
            final couleur = absent ? scheme.error : couleurSucces(context);
            return CheckboxListTile(
              value: absent,
              activeColor: scheme.error,
              checkColor: scheme.onError,
              onChanged: (v) => setState(() {
                if (v == true) {
                  _absents.add(etudiant.id);
                } else {
                  _absents.remove(etudiant.id);
                }
              }),
              title: Text(
                etudiant.nomComplet.isEmpty
                    ? etudiant.email
                    : etudiant.nomComplet,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                absent ? 'Absent' : 'Présent',
                style: TextStyle(
                  color: couleur,
                  fontWeight: FontWeight.w600,
                ),
              ),
              secondary: PastilleIcone(
                absent ? Icons.person_off_rounded : Icons.person_rounded,
                couleur: couleur,
                taille: 36,
              ),
              controlAffinity: ListTileControlAffinity.leading,
            );
          }),
        ],
      ),
    );
  }
}

class _ActionVocale {
  final AppUser etudiant;
  final bool absentAvant;
  final bool absentApres;
  final String texte;

  const _ActionVocale({
    required this.etudiant,
    required this.absentAvant,
    required this.absentApres,
    required this.texte,
  });
}
