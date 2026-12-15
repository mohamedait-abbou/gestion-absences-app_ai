import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../common.dart';

class GroupesScreen extends StatelessWidget {
  const GroupesScreen({super.key});

  void _edit(BuildContext context, [Groupe? g]) {
    final nom = TextEditingController(text: g?.nom ?? '');
    final filiere = TextEditingController(text: g?.filiere ?? '');
    final niveau = TextEditingController(text: g?.niveau ?? '');
    showDialog(context: context, builder: (c) => AlertDialog(
      title: Text(g == null ? 'Nouveau groupe' : 'Modifier le groupe'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nom, decoration: const InputDecoration(labelText: 'Nom (ex: GI-2A)')),
        const SizedBox(height: 8),
        TextField(controller: filiere, decoration: const InputDecoration(labelText: 'Filière')),
        const SizedBox(height: 8),
        TextField(controller: niveau, decoration: const InputDecoration(labelText: 'Niveau')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Annuler')),
        FilledButton(onPressed: () async {
          if (nom.text.trim().isEmpty) return;
          final app = context.read<AppState>();
          await app.referentiel.enregistrerGroupe(id: g?.id, nom: nom.text, filiere: filiere.text, niveau: niveau.text);
          if (c.mounted) Navigator.pop(c);
        }, child: const Text('Enregistrer')),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      body: StreamBuilder<List<Groupe>>(
        stream: app.referentiel.observerGroupes(),
        builder: (context, snap) {
          if (snap.hasError) return ErreurTexte('Erreur: ${snap.error}');
          if (!snap.hasData) return const Chargement();
          final list = snap.data!;
          if (list.isEmpty) return const MessageVide('Aucun groupe. Ajoutez-en un.');
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final g = list[i];
              return ListTile(
                leading: const Icon(Icons.class_),
                title: Text(g.nom),
                subtitle: Text([g.filiere, g.niveau].where((e) => e.isNotEmpty).join(' · ')),
                trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () {
                  confirmer(context, titre: 'Supprimer', message: 'Supprimer le groupe ${g.nom} ?', onOk: () => app.referentiel.supprimerGroupe(g.id));
                }),
                onTap: () => _edit(context, g),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(onPressed: () => _edit(context), child: const Icon(Icons.add)),
    );
  }
}
