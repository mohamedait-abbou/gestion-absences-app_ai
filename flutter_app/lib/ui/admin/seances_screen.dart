import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../common.dart';

class SeancesScreen extends StatefulWidget {
  const SeancesScreen({super.key});
  @override
  State<SeancesScreen> createState() => _SeancesScreenState();
}

class _SeancesScreenState extends State<SeancesScreen> {
  DateTime _jour = DateTime.now();

  void _edit([Seance? s]) {
    final app = context.read<AppState>();
    String? matiereId = s?.matiereId;
    String? groupeId = s?.groupeId;
    DateTime date = s != null ? DateTime.tryParse(s.date) ?? _jour : _jour;
    final hDeb = TextEditingController(text: s?.heureDebut ?? '08:00');
    final hFin = TextEditingController(text: s?.heureFin ?? '10:00');
    int recur = 1;
    String? erreur;

    showDialog(context: context, builder: (c) => StatefulBuilder(builder: (c, setS) {
      return AlertDialog(
        title: Text(s == null ? 'Nouvelle séance' : 'Modifier la séance'),
        content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          StreamBuilder<List<Matiere>>(
            stream: app.referentiel.observerMatieres(),
            builder: (context, snap) {
              final mats = snap.data ?? const <Matiere>[];
              return DropdownButtonFormField<String?>(
                value: matiereId,
                decoration: const InputDecoration(labelText: 'Matière'),
                items: [const DropdownMenuItem(value: null, child: Text('— Sélectionner —')), ...mats.map((m) => DropdownMenuItem(value: m.id, child: Text(m.nom)))],
                onChanged: (v) => setS(() { matiereId = v; final m = mats.where((x) => x.id == v).toList(); if (m.isNotEmpty && m.first.groupeIds.length == 1) groupeId = m.first.groupeIds.first; }),
              );
            },
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<Groupe>>(
            stream: app.referentiel.observerGroupes(),
            builder: (context, snap) {
              final groupes = snap.data ?? const <Groupe>[];
              return DropdownButtonFormField<String?>(
                value: groupeId,
                decoration: const InputDecoration(labelText: 'Groupe'),
                items: [const DropdownMenuItem(value: null, child: Text('— Sélectionner —')), ...groupes.map((g) => DropdownMenuItem(value: g.id, child: Text(g.nom)))],
                onChanged: (v) => setS(() => groupeId = v),
              );
            },
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Text('Date: ${dateFr(fmtDate(date))}')),
            TextButton(onPressed: () async {
              final p = await showDatePicker(context: c, firstDate: DateTime(2024), lastDate: DateTime(2030), initialDate: date);
              if (p != null) setS(() => date = p);
            }, child: const Text('Choisir')),
          ]),
          TextField(controller: hDeb, decoration: const InputDecoration(labelText: 'Heure début (HH:mm)')),
          const SizedBox(height: 8),
          TextField(controller: hFin, decoration: const InputDecoration(labelText: 'Heure fin (HH:mm)')),
          if (s == null) ...[
            const SizedBox(height: 8),
            Row(children: [
              const Expanded(child: Text('Répéter (semaines)')),
              SizedBox(width: 80, child: DropdownButton<int>(value: recur, isExpanded: true, items: [1,2,3,4,6,8,12].map((n) => DropdownMenuItem(value: n, child: Text('$n'))).toList(), onChanged: (v) => setS(() => recur = v ?? 1))),
            ]),
          ],
          if (erreur != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(erreur!, style: const TextStyle(color: Colors.red))),
        ]))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Annuler')),
          FilledButton(onPressed: () async {
            if (matiereId == null || groupeId == null) { setS(() => erreur = 'Matière et groupe obligatoires.'); return; }
            final mats = await app.referentiel.observerMatieres().first;
            final groupes = await app.referentiel.observerGroupes().first;
            final mat = mats.firstWhere((m) => m.id == matiereId);
            final gr = groupes.firstWhere((g) => g.id == groupeId);
            final profId = mat.profId ?? app.session?.id ?? '';
            if (profId.isEmpty) { setS(() => erreur = 'La matière n\'a pas de professeur assigné.'); return; }
            try {
              if (s == null) {
                if (recur <= 1) {
                  await app.seances.enregistrer(matiereId: mat.id, matiereNom: mat.nom, groupeId: gr.id, groupeNom: gr.nom, profId: profId, date: fmtDate(date), heureDebut: hDeb.text.trim(), heureFin: hFin.text.trim());
                } else {
                  await app.seances.enregistrerRecurrence(matiereId: mat.id, matiereNom: mat.nom, groupeId: gr.id, groupeNom: gr.nom, profId: profId, dateDebut: date, heureDebut: hDeb.text.trim(), heureFin: hFin.text.trim(), nbSemaines: recur);
                }
              } else {
                await app.seances.enregistrer(id: s.id, matiereId: mat.id, matiereNom: mat.nom, groupeId: gr.id, groupeNom: gr.nom, profId: profId, date: fmtDate(date), heureDebut: hDeb.text.trim(), heureFin: hFin.text.trim());
              }
              if (c.mounted) Navigator.pop(c);
            } catch (e) {
              setS(() => erreur = '$e');
            }
          }, child: const Text('Enregistrer')),
        ],
      );
    }));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final dateStr = fmtDate(_jour);
    return Scaffold(
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => setState(() => _jour = _jour.subtract(const Duration(days: 1)))),
            Expanded(child: Center(child: Text(dateFr(dateStr), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)))),
            IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => setState(() => _jour = _jour.add(const Duration(days: 1)))),
            TextButton(onPressed: () async { final p = await showDatePicker(context: context, firstDate: DateTime(2024), lastDate: DateTime(2030), initialDate: _jour); if (p!=null) setState(()=>_jour=p); }, child: const Text('Choisir')),
          ]),
        ),
        Expanded(
          child: StreamBuilder<List<Seance>>(
            stream: app.seances.observerParDate(dateStr),
            builder: (context, snap) {
              if (snap.hasError) return ErreurTexte('Erreur: ${snap.error}');
              if (!snap.hasData) return const Chargement();
              final list = snap.data!;
              if (list.isEmpty) return const MessageVide('Aucune séance pour ce jour.');
              return ListView.separated(
                itemCount: list.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final s = list[i];
                  return ListTile(
                    leading: Icon(s.appelFait ? Icons.check_circle : Icons.schedule, color: s.appelFait ? Colors.green : null),
                    title: Text('${s.matiereNom} · ${s.groupeNom}'),
                    subtitle: Text('${s.creneau}${s.appelFait ? ' · appel fait' : ''}'),
                    trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => confirmer(context, titre: 'Supprimer', message: 'Supprimer cette séance ?', onOk: () => app.seances.supprimer(s.id))),
                    onTap: () => _edit(s),
                  );
                },
              );
            },
          ),
        ),
      ]),
      floatingActionButton: FloatingActionButton(onPressed: () => _edit(), child: const Icon(Icons.add)),
    );
  }
}
