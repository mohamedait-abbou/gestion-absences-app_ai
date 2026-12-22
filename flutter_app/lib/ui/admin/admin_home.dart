import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../ia/parametres_ia.dart';
import '../../models/models.dart';
import '../common.dart';
import 'compte_edit.dart';
import 'groupes_screen.dart';
import 'matieres_screen.dart';
import 'seances_screen.dart';
import 'visage_screen.dart';
import 'stats_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});
  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const _ComptesTab(),
      const GroupesScreen(),
      const MatieresScreen(),
      const SeancesScreen(),
      const StatsScreen(),
    ];
    final titres = [
      'Comptes',
      'Groupes',
      'Matières',
      'Séances',
      'Statistiques',
    ];
    return Scaffold(
      appBar: appBarAvecDeconnexion(
        context,
        'Administration',
        sousTitre: titres[_index],
      ),
      body: pages[_index],
      floatingActionButton: _index == 0
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CompteEditScreen()),
              ),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Nouveau compte'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.people_outline_rounded),
            selectedIcon: Icon(Icons.people_rounded),
            label: 'Comptes',
          ),
          NavigationDestination(
            icon: Icon(Icons.class_outlined),
            selectedIcon: Icon(Icons.class_rounded),
            label: 'Groupes',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Matières',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note_rounded),
            label: 'Séances',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Stats',
          ),
        ],
      ),
    );
  }
}

class _ComptesTab extends StatefulWidget {
  const _ComptesTab();
  @override
  State<_ComptesTab> createState() => _ComptesTabState();
}

class _ComptesTabState extends State<_ComptesTab> {
  String _q = '';
  Role? _role;
  String? _groupeId;
  final _recherche = TextEditingController();

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Column(
            children: [
              TextField(
                controller: _recherche,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: 'Rechercher un nom ou un email',
                  suffixIcon: _q.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Effacer',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _recherche.clear();
                            setState(() => _q = '');
                          },
                        ),
                  isDense: true,
                ),
                onChanged: (v) =>
                    setState(() => _q = v.toLowerCase().trim()),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<Role?>(
                      value: _role,
                      isExpanded: true,
                      isDense: true,
                      decoration: const InputDecoration(
                        labelText: 'Rôle',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Tous'),
                        ),
                        ...Role.values.map(
                          (r) => DropdownMenuItem(
                            value: r,
                            child: Text(roleLabel(r)),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _role = v),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: StreamBuilder<List<Groupe>>(
                      stream: app.referentiel.observerGroupes(),
                      builder: (context, snap) {
                        final groupes = snap.data ?? const <Groupe>[];
                        return DropdownButtonFormField<String?>(
                          value: _groupeId,
                          isExpanded: true,
                          isDense: true,
                          decoration: const InputDecoration(
                            labelText: 'Groupe',
                            isDense: true,
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('Tous'),
                            ),
                            ...groupes.map(
                              (g) => DropdownMenuItem(
                                value: g.id,
                                child: Text(
                                  g.nom,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (v) => setState(() => _groupeId = v),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<AppUser>>(
            stream: app.users.observerTous(),
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(child: ErreurTexte('Erreur: ${snap.error}'));
              }
              if (!snap.hasData) return const Chargement();
              var list = snap.data!;
              if (_q.isNotEmpty) {
                list = list
                    .where(
                      (u) =>
                          u.nomComplet.toLowerCase().contains(_q) ||
                          u.email.toLowerCase().contains(_q),
                    )
                    .toList();
              }
              if (_role != null) {
                list = list.where((u) => u.role == _role).toList();
              }
              if (_groupeId != null) {
                list = list.where((u) => u.groupeId == _groupeId).toList();
              }
              if (list.isEmpty) {
                return const MessageVide(
                  'Aucun compte trouvé.',
                  icon: Icons.person_search_outlined,
                  sousTitre: 'Modifiez les filtres ou créez un nouveau compte.',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
                itemCount: list.length + 1,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  if (i == 0) {
                    final etudiants = list
                        .where((u) => u.role == Role.etudiant)
                        .length;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        '${list.length} compte(s) · $etudiants étudiant(s)',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }
                  final u = list[i - 1];
                  final couleurRole = switch (u.role) {
                    Role.admin => scheme.tertiary,
                    Role.prof => scheme.secondary,
                    Role.etudiant => scheme.primary,
                  };
                  final initiale = (u.prenom.isNotEmpty
                          ? u.prenom[0]
                          : (u.nom.isNotEmpty ? u.nom[0] : '?'))
                      .toUpperCase();
                  final visageOk =
                      u.visageEnregistre &&
                      u.visageVersion >= ParametresIA.versionVisage;
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: couleurRole.withValues(alpha: 0.14),
                        foregroundColor: couleurRole,
                        child: Text(
                          initiale,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      title: Text(
                        u.nomComplet.isEmpty ? u.email : u.nomComplet,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              ChipStatut(
                                roleLabel(u.role),
                                couleur: couleurRole,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  u.email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          if (u.role == Role.etudiant) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  visageOk
                                      ? Icons.verified_rounded
                                      : Icons.face_retouching_natural,
                                  size: 14,
                                  color: visageOk
                                      ? couleurSucces(context)
                                      : u.visageEnregistre
                                      ? couleurAlerte(context)
                                      : scheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    !u.visageEnregistre
                                        ? 'Visage non enregistré'
                                        : visageOk
                                        ? 'Visage à jour'
                                        : 'Visage à ré-enregistrer',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: visageOk
                                          ? couleurSucces(context)
                                          : u.visageEnregistre
                                          ? couleurAlerte(context)
                                          : scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                      trailing: PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert_rounded),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        onSelected: (v) async {
                          if (v == 'edit') {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CompteEditScreen(user: u),
                              ),
                            );
                          } else if (v == 'visage') {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    EnregistrementVisageScreen(user: u),
                              ),
                            );
                          } else if (v == 'delete') {
                            confirmer(
                              context,
                              titre: 'Supprimer le compte',
                              message:
                                  'Supprimer ${u.nomComplet.isEmpty ? u.email : u.nomComplet} ?\n(Le compte Auth sera supprimé par la Cloud Function.)',
                              destructif: true,
                              onOk: () async {
                                try {
                                  await app.users.supprimer(u.id);
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Erreur: $e')),
                                    );
                                  }
                                }
                              },
                            );
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit_outlined, size: 18),
                                SizedBox(width: 10),
                                Text('Modifier'),
                              ],
                            ),
                          ),
                          if (u.role == Role.etudiant)
                            const PopupMenuItem(
                              value: 'visage',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.face_retouching_natural,
                                    size: 18,
                                  ),
                                  SizedBox(width: 10),
                                  Text('Enregistrer le visage'),
                                ],
                              ),
                            ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: scheme.error,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Supprimer',
                                  style: TextStyle(color: scheme.error),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CompteEditScreen(user: u),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class AdminFab extends StatelessWidget {
  final VoidCallback onPressed;
  final String label;
  const AdminFab({super.key, required this.onPressed, required this.label});
  @override
  Widget build(BuildContext context) => FloatingActionButton.extended(
    onPressed: onPressed,
    icon: const Icon(Icons.add_rounded),
    label: Text(label),
  );
}
