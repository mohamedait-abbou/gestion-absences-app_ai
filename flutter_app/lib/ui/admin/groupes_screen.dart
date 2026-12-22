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
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(g == null ? 'Nouveau groupe' : 'Modifier le groupe'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nom,
                decoration: const InputDecoration(
                  labelText: 'Nom du groupe',
                  hintText: 'Ex : GI-2A',
                  prefixIcon: Icon(Icons.class_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: filiere,
                decoration: const InputDecoration(
                  labelText: 'Filière',
                  prefixIcon: Icon(Icons.account_tree_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: niveau,
                decoration: const InputDecoration(
                  labelText: 'Niveau',
                  prefixIcon: Icon(Icons.stairs_outlined),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () async {
              if (nom.text.trim().isEmpty) return;
              final app = context.read<AppState>();
              await app.referentiel.enregistrerGroupe(
                id: g?.id,
                nom: nom.text,
                filiere: filiere.text,
                niveau: niveau.text,
              );
              if (c.mounted) Navigator.pop(c);
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: StreamBuilder<List<Groupe>>(
        stream: app.referentiel.observerGroupes(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: ErreurTexte('Erreur: ${snap.error}'));
          }
          if (!snap.hasData) return const Chargement();
          final list = snap.data!;
          if (list.isEmpty) {
            return const MessageVide(
              'Aucun groupe pour le moment.',
              icon: Icons.class_outlined,
              sousTitre: 'Appuyez sur + pour créer votre premier groupe.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final g = list[i];
              final sousTitre = [g.filiere, g.niveau]
                  .where((e) => e.isNotEmpty)
                  .join(' · ');
              return Card(
                child: ListTile(
                  leading: const PastilleIcone(Icons.class_rounded),
                  title: Text(g.nom),
                  subtitle: sousTitre.isEmpty
                      ? const Text('Filière et niveau non précisés')
                      : Text(sousTitre),
                  trailing: IconButton(
                    tooltip: 'Supprimer',
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    onPressed: () {
                      confirmer(
                        context,
                        titre: 'Supprimer le groupe',
                        message: 'Supprimer le groupe ${g.nom} ?',
                        destructif: true,
                        onOk: () => app.referentiel.supprimerGroupe(g.id),
                      );
                    },
                  ),
                  onTap: () => _edit(context, g),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nouveau groupe'),
      ),
    );
  }
}
