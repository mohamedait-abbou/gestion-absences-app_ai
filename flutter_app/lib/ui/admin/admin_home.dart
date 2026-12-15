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
      appBar: appBarAvecDeconnexion(context, 'Admin · ${titres[_index]}'),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Comptes',
          ),
          NavigationDestination(
            icon: Icon(Icons.class_outlined),
            selectedIcon: Icon(Icons.class_),
            label: 'Groupes',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Matières',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note),
            label: 'Séances',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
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

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  labelText: 'Rechercher (nom, email)',
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _q = v.toLowerCase().trim()),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<Role?>(
                      value: _role,
                      isExpanded: true,
                      isDense: true,
                      decoration: const InputDecoration(labelText: 'Rôle'),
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
                  const SizedBox(width: 8),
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
              if (snap.hasError) return ErreurTexte('Erreur: ${snap.error}');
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
              if (_role != null)
                list = list.where((u) => u.role == _role).toList();
              if (_groupeId != null)
                list = list.where((u) => u.groupeId == _groupeId).toList();
              if (list.isEmpty) return const MessageVide('Aucun compte.');
              return ListView.separated(
                itemCount: list.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final u = list[i];
                  return ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        (u.prenom.isNotEmpty ? u.prenom[0] : '?').toUpperCase(),
                      ),
                    ),
                    title: Text(u.nomComplet.isEmpty ? u.email : u.nomComplet),
                    subtitle: Text(
                      '${roleLabel(u.role)} · ${u.email}'
                      '${u.visageEnregistre ? (u.visageVersion >= ParametresIA.versionVisage ? ' · visage OK' : ' · visage à ré-enregistrer') : ''}',
                    ),
                    trailing: PopupMenuButton<String>(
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
                            onOk: () async {
                              try {
                                await app.users.supprimer(u.id);
                              } catch (e) {
                                if (context.mounted)
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Erreur: $e')),
                                  );
                              }
                            },
                          );
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Text('Modifier'),
                        ),
                        if (u.role == Role.etudiant)
                          const PopupMenuItem(
                            value: 'visage',
                            child: Text('Enregistrer le visage'),
                          ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Supprimer'),
                        ),
                      ],
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CompteEditScreen(user: u),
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
    icon: const Icon(Icons.add),
    label: Text(label),
  );
}
