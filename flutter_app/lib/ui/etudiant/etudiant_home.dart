import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../models/models.dart';
import '../common.dart';
import 'reclamation_screen.dart';

class EtudiantHomeScreen extends StatefulWidget {
  const EtudiantHomeScreen({super.key});
  @override
  State<EtudiantHomeScreen> createState() => _EtudiantHomeScreenState();
}

class _EtudiantHomeScreenState extends State<EtudiantHomeScreen> {
  int _index = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [const _MesAbsencesTab(), const _MesReclamationsTab()];
    final titres = ['Mes absences', 'Mes réclamations'];
    return Scaffold(
      appBar: appBarAvecDeconnexion(context, 'Étudiant · ${titres[_index]}'),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.event_busy_outlined), selectedIcon: Icon(Icons.event_busy), label: 'Absences'),
          NavigationDestination(icon: Icon(Icons.feedback_outlined), selectedIcon: Icon(Icons.feedback), label: 'Réclamations'),
        ],
      ),
      floatingActionButton: _index == 1
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NouvelleReclamationScreen())),
              icon: const Icon(Icons.add),
              label: const Text('Réclamer'),
            )
          : null,
    );
  }
}

class _MesAbsencesTab extends StatelessWidget {
  const _MesAbsencesTab();
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final uid = app.session?.id ?? '';
    return StreamBuilder<List<Absence>>(
      stream: app.absences.observerPourEtudiant(uid),
      builder: (context, snap) {
        if (snap.hasError) return ErreurTexte('Erreur: ${snap.error}');
        if (!snap.hasData) return const Chargement();
        final list = snap.data!;
        final total = list.length;
        final nonJust = list.where((a) => a.statut == StatutAbsence.absent).length;
        final just = list.where((a) => a.statut == StatutAbsence.justifie).length;

        final parMatiere = <String, int>{};
        for (final a in list) {
          final k = a.matiereNom.isEmpty ? a.matiereId : a.matiereNom;
          parMatiere[k] = (parMatiere[k] ?? 0) + 1;
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (nonJust >= 5)
              Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    const Icon(Icons.warning_amber, color: Colors.red),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Alerte : vous avez $nonJust absences non justifiées (seuil : 5).', style: const TextStyle(color: Colors.red))),
                  ]),
                ),
              ),
            Wrap(spacing: 8, runSpacing: 8, children: [
              Chip(label: Text('Total: $total')),
              Chip(label: Text('Non justifiées: $nonJust'), backgroundColor: Colors.orange.shade50),
              Chip(label: Text('Justifiées: $just'), backgroundColor: Colors.green.shade50),
            ]),
            const SizedBox(height: 12),
            Text('Par matière', style: Theme.of(context).textTheme.titleMedium),
            if (parMatiere.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('Aucune absence.'))
            else ...parMatiere.entries.map((e) => ListTile(dense: true, leading: const Icon(Icons.menu_book_outlined), title: Text(e.key), trailing: Text('${e.value}'))),
            const Divider(height: 24),
            Text('Détail', style: Theme.of(context).textTheme.titleMedium),
            if (list.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: MessageVide('Aucune absence enregistrée.'))
            else ...list.map((a) => Card(
                  child: ListTile(
                    leading: Icon(a.statut == StatutAbsence.justifie ? Icons.verified : Icons.close, color: a.statut == StatutAbsence.justifie ? Colors.green : Colors.red),
                    title: Text(a.matiereNom.isEmpty ? 'Matière' : a.matiereNom),
                    subtitle: Text('${dateFr(a.date)} ${a.heureDebut} · ${a.statut == StatutAbsence.justifie ? 'Justifiée' : 'Non justifiée'} · ${a.mode == ModeSaisie.ia ? 'IA' : 'Manuel'}'),
                    trailing: a.statut == StatutAbsence.absent
                        ? TextButton(
                            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NouvelleReclamationScreen(absence: a))),
                            child: const Text('Réclamer'),
                          )
                        : null,
                  ),
                )),
          ],
        );
      },
    );
  }
}

class _MesReclamationsTab extends StatelessWidget {
  const _MesReclamationsTab();
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final uid = app.session?.id ?? '';
    return StreamBuilder<List<Reclamation>>(
      stream: app.reclamations.observerPourEtudiant(uid),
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
            Color c;
            switch (r.statut) {
              case StatutReclamation.acceptee: c = Colors.green; break;
              case StatutReclamation.refusee: c = Colors.red; break;
              case StatutReclamation.enAttente: c = Colors.orange; break;
            }
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(r.matiereNom.isEmpty ? 'Réclamation' : r.matiereNom, style: const TextStyle(fontWeight: FontWeight.bold))),
                    Chip(label: Text(statutReclamationLabel(r.statut)), backgroundColor: c.withOpacity(0.15), labelStyle: TextStyle(color: c)),
                  ]),
                  Text('Absence du ${dateFr(r.dateAbsence)}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 6),
                  Text(r.message),
                  if (r.reponseProf != null && r.reponseProf!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('Réponse du prof : ${r.reponseProf}', style: const TextStyle(fontStyle: FontStyle.italic)),
                  ],
                ]),
              ),
            );
          },
        );
      },
    );
  }
}
