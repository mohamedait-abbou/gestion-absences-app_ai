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
    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) {
          return AlertDialog(
            title: Text(m == null ? 'Nouvelle matière' : 'Modifier la matière'),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nom,
                      decoration: const InputDecoration(
                        labelText: 'Nom de la matière',
                        prefixIcon: Icon(Icons.menu_book_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    StreamBuilder<List<AppUser>>(
                      stream: app.users.observerTous(),
                      builder: (context, snap) {
                        final profs = (snap.data ?? [])
                            .where((u) => u.role == Role.prof)
                            .toList();
                        if (profId != null &&
                            !profs.any((p) => p.id == profId) &&
                            snap.hasData) {
                          profId = null;
                        }
                        return DropdownButtonFormField<String?>(
                          value: profId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Professeur',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('— Aucun —'),
                            ),
                            ...profs.map(
                              (p) => DropdownMenuItem(
                                value: p.id,
                                child: Text(
                                  p.nomComplet.isEmpty
                                      ? p.email
                                      : p.nomComplet,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (v) => setS(() => profId = v),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Groupes concernés',
                        style: Theme.of(c).textTheme.titleSmall,
                      ),
                    ),
                    const SizedBox(height: 4),
                    StreamBuilder<List<Groupe>>(
                      stream: app.referentiel.observerGroupes(),
                      builder: (context, snap) {
                        final groupes = snap.data ?? const <Groupe>[];
                        if (groupes.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text('Aucun groupe disponible.'),
                            ),
                          );
                        }
                        return Column(
                          children: groupes
                              .map(
                                (g) => CheckboxListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
                                  title: Text(g.nom),
                                  value: selectedGroupes.contains(g.id),
                                  onChanged: (v) => setS(() {
                                    if (v == true) {
                                      selectedGroupes.add(g.id);
                                    } else {
                                      selectedGroupes.remove(g.id);
                                    }
                                  }),
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),
                  ],
                ),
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
                  await app.referentiel.enregistrerMatiere(
                    id: m?.id,
                    nom: nom.text,
                    profId: profId,
                    groupeIds: selectedGroupes.toList(),
                  );
                  if (c.mounted) Navigator.pop(c);
                },
                child: const Text('Enregistrer'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: StreamBuilder<List<AppUser>>(
        stream: app.users.observerTous(),
        builder: (context, usersSnap) {
          final users = usersSnap.data ?? const <AppUser>[];
          return StreamBuilder<List<Matiere>>(
            stream: app.referentiel.observerMatieres(),
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(child: ErreurTexte('Erreur: ${snap.error}'));
              }
              if (!snap.hasData) return const Chargement();
              final list = snap.data!;
              if (list.isEmpty) {
                return const MessageVide(
                  'Aucune matière pour le moment.',
                  icon: Icons.menu_book_outlined,
                  sousTitre: 'Appuyez sur + pour ajouter une matière.',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final m = list[i];
                  final profs = users
                      .where((u) => u.id == m.profId)
                      .toList();
                  final nomProf = profs.isEmpty
                      ? 'Aucun professeur assigné'
                      : (profs.first.nomComplet.isEmpty
                            ? profs.first.email
                            : profs.first.nomComplet);
                  return Card(
                    child: ListTile(
                      leading: PastilleIcone(
                        Icons.menu_book_rounded,
                        couleur: m.profId == null
                            ? couleurAlerte(context)
                            : scheme.primary,
                      ),
                      title: Text(m.nom),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: 2),
                          Text(
                            nomProf,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: m.profId == null
                                  ? couleurAlerte(context)
                                  : scheme.onSurfaceVariant,
                              fontWeight: m.profId == null
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${m.groupeIds.length} groupe(s)',
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      trailing: IconButton(
                        tooltip: 'Supprimer',
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: scheme.error,
                        ),
                        onPressed: () {
                          confirmer(
                            context,
                            titre: 'Supprimer la matière',
                            message: 'Supprimer ${m.nom} ?',
                            destructif: true,
                            onOk: () =>
                                app.referentiel.supprimerMatiere(m.id),
                          );
                        },
                      ),
                      onTap: () => _edit(context, m),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nouvelle matière'),
      ),
    );
  }
}
