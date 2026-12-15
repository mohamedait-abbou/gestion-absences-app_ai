import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../models/models.dart';
import '../../models/resultat_appel.dart';
import '../common.dart';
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.read<AppState>();
    try {
      final users = await app.users.observerTous().first;
      final etus = users.where((u) => u.role == Role.etudiant && u.groupeId == widget.seance.groupeId).toList()
        ..sort((a, b) => a.nomComplet.compareTo(b.nomComplet));
      // Précharger absences existantes de la séance
      final abs = await app.absences
          .observerPourSeance(widget.seance.id, profId: widget.seance.profId)
          .first;
      _absents
        ..clear()
        ..addAll(abs.map((a) => a.etudiantId));
      setState(() { _etudiants = etus; _loading = false; });
      _appliquerResultatIaSiPresent();
    } catch (e) {
      setState(() { _erreur = '$e'; _loading = false; });
    }
  }

  void _appliquerResultatIaSiPresent() {
    final app = context.read<AppState>();
    final res = app.resultatAppelEnAttente;
    if (res == null || res.seanceId != widget.seance.id || _initialisedFromResult) return;
    setState(() {
      _absents
        ..clear()
        ..addAll(res.absents);
      _initialisedFromResult = true;
    });
    // On garde le résultat (pour afficher les inconnus) jusqu'à validation.
  }

  Future<void> _valider({required ModeSaisie mode}) async {
    setState(() { _saving = true; _erreur = null; });
    final app = context.read<AppState>();
    try {
      final absentsUsers = _etudiants.where((e) => _absents.contains(e.id)).toList();
      await app.absences.enregistrerAppel(seance: widget.seance, absents: absentsUsers, mode: mode);
      app.setResultatAppel(null);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Appel enregistré (${absentsUsers.length} absent(s)).')));
      Navigator.pop(context);
    } catch (e) {
      setState(() => _erreur = 'Erreur: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _ouvrirVideo() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => VideoAppelScreen(seance: widget.seance, etudiants: _etudiants)));
    if (!mounted) return;
    // Une nouvelle analyse doit remplacer le résultat précédent (même séance).
    _initialisedFromResult = false;
    _appliquerResultatIaSiPresent();
    setState(() {}); // refresh inconnus
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final res = app.resultatAppelEnAttente;
    final hasIaResult = res != null && res.seanceId == widget.seance.id;
    return Scaffold(
      appBar: AppBar(title: Text('Appel · ${widget.seance.matiereNom}')),
      body: _loading
          ? const Chargement(message: 'Chargement des étudiants...')
          : _erreur != null
              ? Center(child: ErreurTexte(_erreur!))
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${widget.seance.groupeNom} · ${dateFr(widget.seance.date)} · ${widget.seance.creneau}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text('${_etudiants.length} étudiant(s) · ${_absents.length} absent(s)', style: const TextStyle(color: Colors.grey)),
                        const SizedBox(height: 8),
                        Row(children: [
                          OutlinedButton.icon(onPressed: _ouvrirVideo, icon: const Icon(Icons.videocam), label: const Text('Appel par vidéo (IA)')),
                          const SizedBox(width: 8),
                          TextButton(onPressed: () => setState(() => _absents.clear()), child: const Text('Tout présent')),
                        ]),
                        if (hasIaResult) ...[
                          const SizedBox(height: 6),
                          Text('Résultat IA : ${res.presents.length} reconnu(s), ${res.absents.length} non reconnu(s), ${res.imagesAnalysees} images analysées.', style: const TextStyle(fontSize: 12, color: Colors.blueGrey)),
                        ],
                      ]),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: ListView.builder(
                        itemCount: _etudiants.length + ((hasIaResult && res.visagesInconnus.isNotEmpty) ? 1 : 0),
                        itemBuilder: (context, i) {
                          if (hasIaResult && res.visagesInconnus.isNotEmpty && i == _etudiants.length) {
                            return _InconnusSection(
                              inconnus: res.visagesInconnus,
                              etudiants: _etudiants,
                              onAssocier: (visageId, etudiantId) {
                                // associer = marquer présent
                                setState(() { _absents.remove(etudiantId); });
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Visage associé : étudiant marqué présent.')));
                              },
                            );
                          }
                          final e = _etudiants[i];
                          final absent = _absents.contains(e.id);
                          final reconnu = hasIaResult && res.presents.any((p) => p.etudiantId == e.id);
                          return CheckboxListTile(
                            value: absent,
                            onChanged: (v) => setState(() { if (v == true) _absents.add(e.id); else _absents.remove(e.id); }),
                            title: Text(e.nomComplet.isEmpty ? e.email : e.nomComplet),
                            subtitle: Text(absent ? 'Absent' : 'Présent' + (reconnu ? ' (reconnu IA)' : '') + (!e.visageEnregistre ? ' · visage non enregistré' : '')),
                            secondary: Icon(absent ? Icons.person_off : Icons.person, color: absent ? Colors.red : Colors.green),
                            controlAffinity: ListTileControlAffinity.leading,
                          );
                        },
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _saving ? null : () => _valider(mode: hasIaResult ? ModeSaisie.ia : ModeSaisie.manuel),
                            icon: _saving ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.check),
                            label: Text(_saving ? 'Enregistrement...' : 'Valider l\'appel'),
                          ),
                        ),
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
  const _InconnusSection({required this.inconnus, required this.etudiants, required this.onAssocier});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Divider(),
        Text('Visages non reconnus (${inconnus.length})', style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('Vous pouvez associer un visage à un étudiant (correction manuelle).', style: TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 8),
        ...inconnus.map((v) => Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.memory(v.recadragePng, width: 72, height: 72, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Vu dans ${v.nbImages} image(s)'),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      isDense: true,
                      decoration: const InputDecoration(labelText: 'Associer à...', isDense: true),
                      items: etudiants.map((e) => DropdownMenuItem(value: e.id, child: Text(e.nomComplet.isEmpty ? e.email : e.nomComplet, overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (id) { if (id != null) onAssocier(v.id, id); },
                    ),
                  ])),
                ]),
              ),
            )),
      ]),
    );
  }
}
