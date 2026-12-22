import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../common.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    return StreamBuilder<List<Absence>>(
      stream: app.absences.observerToutes(),
      builder: (context, absSnap) {
        if (absSnap.hasError) {
          return Center(child: ErreurTexte('Erreur: ${absSnap.error}'));
        }
        if (!absSnap.hasData) return const Chargement();
        final absences = absSnap.data!;
        return StreamBuilder<List<AppUser>>(
          stream: app.users.observerTous(),
          builder: (context, userSnap) {
            final users = userSnap.data ?? const <AppUser>[];
            final etudiants = users
                .where((u) => u.role == Role.etudiant)
                .toList();
            final totalAbs = absences.length;
            final nonJust = absences
                .where((a) => a.statut == StatutAbsence.absent)
                .length;
            final just = absences
                .where((a) => a.statut == StatutAbsence.justifie)
                .length;

            // par matière
            final parMatiere = <String, int>{};
            for (final a in absences) {
              final k = a.matiereNom.isEmpty ? a.matiereId : a.matiereNom;
              parMatiere[k] = (parMatiere[k] ?? 0) + 1;
            }
            final matEntries = parMatiere.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value));
            final maxMatiere = matEntries.isEmpty ? 1 : matEntries.first.value;

            // top étudiants (non justifiées)
            final parEtudiant = <String, int>{};
            for (final a in absences.where(
              (a) => a.statut == StatutAbsence.absent,
            )) {
              parEtudiant[a.etudiantId] = (parEtudiant[a.etudiantId] ?? 0) + 1;
            }
            final top = parEtudiant.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value));
            String nomEtudiant(String id) {
              final u = etudiants.where((e) => e.id == id).toList();
              if (u.isEmpty) return id;
              return u.first.nomComplet.isEmpty
                  ? u.first.email
                  : u.first.nomComplet;
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: 'Étudiants',
                        value: '${etudiants.length}',
                        icon: Icons.people_alt_rounded,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        label: 'Absences (total)',
                        value: '$totalAbs',
                        icon: Icons.event_busy_rounded,
                        color: scheme.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: 'Non justifiées',
                        value: '$nonJust',
                        icon: Icons.warning_amber_rounded,
                        color: couleurAlerte(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        label: 'Justifiées',
                        value: '$just',
                        icon: Icons.verified_rounded,
                        color: couleurSucces(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const SectionTitre(
                  'Absences par matière',
                  icone: Icons.menu_book_rounded,
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: matEntries.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text('Aucune donnée pour le moment.'),
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < matEntries.length && i < 10; i++)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 7,
                                  ),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              matEntries[i].key,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Text(
                                            '${matEntries[i].value}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(99),
                                        child: LinearProgressIndicator(
                                          value:
                                              matEntries[i].value / maxMatiere,
                                          minHeight: 6,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 22),
                const SectionTitre(
                  'Étudiants les plus absents',
                  icone: Icons.person_off_rounded,
                ),
                const SizedBox(height: 4),
                Text(
                  'Absences non justifiées',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: top.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('Aucune donnée pour le moment.'),
                        )
                      : Column(
                          children: [
                            for (var i = 0; i < top.length && i < 10; i++) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  color: scheme.outlineVariant.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                              ListTile(
                                leading: CircleAvatar(
                                  radius: 18,
                                  backgroundColor:
                                      (top[i].value >= 5
                                              ? scheme.error
                                              : scheme.primary)
                                          .withValues(alpha: 0.13),
                                  foregroundColor: top[i].value >= 5
                                      ? scheme.error
                                      : scheme.primary,
                                  child: Text(
                                    '${i + 1}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  nomEtudiant(top[i].key),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: top[i].value >= 5
                                    ? Text(
                                        'Seuil atteint (≥ 5 absences)',
                                        style: TextStyle(
                                          color: scheme.error,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      )
                                    : null,
                                trailing: ChipStatut(
                                  '${top[i].value}',
                                  couleur: top[i].value >= 5
                                      ? scheme.error
                                      : scheme.primary,
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PastilleIcone(icon, couleur: color, taille: 40),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
