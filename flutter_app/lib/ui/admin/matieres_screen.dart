import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../common.dart';

class MatieresScreen extends StatelessWidget {
  const MatieresScreen({super.key});

  void _edit(BuildContext context, [Matiere? m]) {
    final app = context.read<AppState>();
    final nom = TextEditingController(text: m?.nom ?? '');
    String? profId = m?.profId;
    final selectedGroupes = <String>{...(m?.groupeIds ?? const [])};
    showDialog(context: context, builder: (c) => StatefulBuilder(builder: (c, setS) {
      return AlertDialog(
        title: Text(m == null ? 'Nouvelle matière' : 'Modifier la matière'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: nom, decoration: const InputDecoration(labelText: 'Nom de la matière')),
            const SizedBox(height: 8),
            StreamBuilder<List<AppUser>>(
              stream: app.users.observerTous(),
              builder: (context, snap) {
                final profs = (snap.data ?? []).where((u) => u.role == Role.prof).toList();
                return DropdownButtonFormField<String?>(
                  value: profId,
                  decoration: const InputDecoration(labelText: 'Professeur'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('— Aucun —')),
                    ...profs.map((p) => DropdownMenuItem(value: p.id, child: Text(p.nomComplet.isEmpty ? p.email : p.nomComplet))),
                  ],
                  onChanged: (v) => setS(() => profId = v),
                );
              },
            ),
            const SizedBox(height: 12),
            const Align(alignment: Alignment.centerLeft, child: Text('Groupes', style: TextStyle(fontWeight: FontWeight.w600))),
            StreamBuilder<List<Groupe>>(
              stream: app.referentiel.observerGroupes(),
              builder: (context, snap) {
                final groupes = snap.data ?? const <Groupe>[];
                return Column(children: groupes.map((g) => CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(g.nom),
                  value: selectedGroupes.contains(g.id),
                  onChanged: (v) => setS(() { if (v == true) selectedGroupes.add(g.id); else selectedGroupes.remove(g.id); }),
                )).toList());
              },
            ),
          ])),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Annuler')),
          FilledButton(onPressed: () async {
            if (nom.text.trim().isEmpty) return;
            await app.referentiel.enregistrerMatiere(id: m?.id, nom: nom.text, profId: profId, groupeIds: selectedGroupes.toList());
            if (c.mounted) Navigator.pop(c);
          }, child: const Text('Enregistrer')),
        ],
      );
    }));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      body: StreamBuilder<List<Matiere>>(
        stream: app.referentiel.observerMatieres(),
        builder: (context, snap) {
          if (snap.hasError) return ErreurTexte('Erreur: ${snap.error}');
          if (!snap.hasData) return const Chargement();
          final list = snap.data!;
          if (list.isEmpty) return const MessageVide('Aucune matière.');
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final m = list[i];
              return ListTile(
                leading: const Icon(Icons.menu_book),
                title: Text(m.nom),
                subtitle: Text('${m.groupeIds.length} groupe(s)'),
                trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () {
                  confirmer(context, titre: 'Supprimer', message: 'Supprimer ${m.nom} ?', onOk: () => app.referentiel.supprimerMatiere(m.id));
                }),
                onTap: () => _edit(context, m),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(onPressed: () => _edit(context), child: const Icon(Icons.add)),
    );
  }
}
