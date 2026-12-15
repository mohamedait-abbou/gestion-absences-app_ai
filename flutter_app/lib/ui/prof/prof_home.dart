import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../models/models.dart';
import '../common.dart';
import 'appel_screen.dart';

class ProfHomeScreen extends StatefulWidget {
  const ProfHomeScreen({super.key});
  @override
  State<ProfHomeScreen> createState() => _ProfHomeScreenState();
}

class _ProfHomeScreenState extends State<ProfHomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [const _SeancesDuJourTab(), const _HistoriqueTab(), const _ReclamationsProfTab()];
    final titres = ['Séances du jour', 'Historique', 'Réclamations'];
    return Scaffold(
      appBar: appBarAvecDeconnexion(context, 'Professeur · ${titres[_index]}'),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: 'Séances'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Historique'),
          NavigationDestination(icon: Icon(Icons.inbox_outlined), selectedIcon: Icon(Icons.inbox), label: 'Réclamations'),
        ],
      ),
    );
  }
}

class _SeancesDuJourTab extends StatelessWidget {
  const _SeancesDuJourTab();
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final profId = app.session?.id ?? '';
    final today = fmtDate(DateTime.now());
    return StreamBuilder<List<Seance>>(
      stream: app.seances.observerPourProf(profId, today),
      builder: (context, snap) {
        if (snap.hasError) return ErreurTexte('Erreur: ${snap.error}');
        if (!snap.hasData) return const Chargement();
        final list = snap.data!;
        if (list.isEmpty) return const MessageVide('Aucune séance aujourd\'hui.', icon: Icons.event_available);
        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final s = list[i];
            return Card(
              child: ListTile(
                leading: Icon(s.appelFait ? Icons.check_circle : Icons.radio_button_unchecked, color: s.appelFait ? Colors.green : Colors.orange),
                title: Text('${s.matiereNom} · ${s.groupeNom}'),
                subtitle: Text('${s.creneau}\n${s.appelFait ? "Appel effectué" : "Appel non fait"}'),
                isThreeLine: true,
                trailing: FilledButton.tonal(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AppelScreen(seance: s))),
                  child: Text(s.appelFait ? 'Revoir' : 'Faire l\'appel'),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _HistoriqueTab extends StatelessWidget {
  const _HistoriqueTab();
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final profId = app.session?.id ?? '';
    // Absences du prof (toutes dates). Requête simple, tri côté Dart : pas d'index.
    return StreamBuilder<List<Absence>>(
      stream: app.absences.observerPourProf(profId),
      builder: (context, snap) {
        if (snap.hasError) return ErreurTexte('Erreur: ${snap.error}');
        if (!snap.hasData) return const Chargement();
        final list = snap.data!;
        if (list.isEmpty) return const MessageVide('Aucun historique.');
        // Grouper par seanceId
        final bySeance = <String, List<Absence>>{};
        for (final a in list) {
          bySeance.putIfAbsent(a.seanceId, () => []).add(a);
        }
        final entries = bySeance.entries.toList()
          ..sort((a, b) => (b.value.first.date).compareTo(a.value.first.date));
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: entries.length,
          itemBuilder: (context, i) {
            final abs = entries[i].value;
            final a0 = abs.first;
            return Card(
              child: ListTile(
                leading: const Icon(Icons.history),
                title: Text('${a0.matiereNom} · ${dateFr(a0.date)} ${a0.heureDebut}'),
                subtitle: Text('${abs.length} absent(s): ${abs.map((e) => e.etudiantNom).where((n) => n.isNotEmpty).take(4).join(', ')}${abs.length > 4 ? '…' : ''}'),
              ),
            );
          },
        );
      },
    );
  }
}

class _ReclamationsProfTab extends StatelessWidget {
  const _ReclamationsProfTab();
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final profId = app.session?.id ?? '';
    return StreamBuilder<List<Reclamation>>(
      stream: app.reclamations.observerPourProf(profId),
      builder: (context, snap) {
        if (snap.hasError) return ErreurTexte('Erreur: ${snap.error}');
        if (!snap.hasData) return const Chargement();
        final list = snap.data!;
        if (list.isEmpty) return const MessageVide('Aucune réclamation.');
        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final r = list[i];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text('${r.etudiantNom} · ${r.matiereNom}', style: const TextStyle(fontWeight: FontWeight.bold))),
                    Chip(label: Text(statutReclamationLabel(r.statut))),
                  ]),
                  Text('Absence du ${dateFr(r.dateAbsence)}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 6),
                  Text(r.message),
                  if (r.justificatifUrl != null && r.justificatifUrl!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: InkWell(
                        onTap: () => showDialog(context: context, builder: (_) => Dialog(child: InteractiveViewer(child: Image.network(r.justificatifUrl!)))),
                        child: Image.network(r.justificatifUrl!, height: 120, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Text('Justificatif (image)')),
                      ),
                    ),
                  if (r.statut == StatutReclamation.enAttente) ...[
                    const SizedBox(height: 8),
                    Row(children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.close, color: Colors.red),
                        label: const Text('Refuser'),
                        onPressed: () => _repondre(context, r, false),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        icon: const Icon(Icons.check),
                        label: const Text('Accepter (justifier)'),
                        onPressed: () => _repondre(context, r, true),
                      ),
                    ]),
                  ] else if (r.reponseProf != null && r.reponseProf!.isNotEmpty)
                    Padding(padding: const EdgeInsets.only(top: 8), child: Text('Votre réponse : ${r.reponseProf}', style: const TextStyle(fontStyle: FontStyle.italic))),
                ]),
              ),
            );
          },
        );
      },
    );
  }

  void _repondre(BuildContext context, Reclamation r, bool accepter) {
    final ctrl = TextEditingController();
    showDialog(context: context, builder: (c) => AlertDialog(
      title: Text(accepter ? 'Accepter la réclamation' : 'Refuser la réclamation'),
      content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Commentaire (optionnel)'), maxLines: 3),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Annuler')),
        FilledButton(onPressed: () async {
          await context.read<AppState>().reclamations.repondre(reclamation: r, accepter: accepter, commentaire: ctrl.text);
          if (c.mounted) Navigator.pop(c);
        }, child: const Text('Confirmer')),
      ],
    ));
  }
}
