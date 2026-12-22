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
      appBar: appBarAvecDeconnexion(
        context,
        'Espace étudiant',
        sousTitre: titres[_index],
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.event_busy_outlined),
            selectedIcon: Icon(Icons.event_busy_rounded),
            label: 'Absences',
          ),
          NavigationDestination(
            icon: Icon(Icons.feedback_outlined),
            selectedIcon: Icon(Icons.feedback_rounded),
            label: 'Réclamations',
          ),
        ],
      ),
      floatingActionButton: _index == 1
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NouvelleReclamationScreen(),
                ),
              ),
              icon: const Icon(Icons.add_rounded),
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
    final scheme = Theme.of(context).colorScheme;
    final uid = app.session?.id ?? '';
    return StreamBuilder<List<Absence>>(
      stream: app.absences.observerPourEtudiant(uid),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: ErreurTexte('Erreur: ${snap.error}'));
        }
        if (!snap.hasData) return const Chargement();
        final list = snap.data!;
        final total = list.length;
        final nonJust = list
            .where((a) => a.statut == StatutAbsence.absent)
            .length;
        final just = list
            .where((a) => a.statut == StatutAbsence.justifie)
            .length;

        final parMatiere = <String, int>{};
        for (final a in list) {
          final k = a.matiereNom.isEmpty ? a.matiereId : a.matiereNom;
          parMatiere[k] = (parMatiere[k] ?? 0) + 1;
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            if (nonJust >= 5) ...[
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: scheme.errorContainer.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: scheme.error.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: scheme.error,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Alerte : vous avez $nonJust absences non justifiées (seuil : 5).',
                        style: TextStyle(
                          color: scheme.onErrorContainer,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: _MiniStat(
                    label: 'Total',
                    valeur: total,
                    couleur: scheme.primary,
                    icone: Icons.event_busy_rounded,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniStat(
                    label: 'Non justifiées',
                    valeur: nonJust,
                    couleur: couleurAlerte(context),
                    icone: Icons.warning_amber_rounded,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniStat(
                    label: 'Justifiées',
                    valeur: just,
                    couleur: couleurSucces(context),
                    icone: Icons.verified_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const SectionTitre(
              'Par matière',
              icone: Icons.menu_book_rounded,
            ),
            const SizedBox(height: 10),
            Card(
              child: parMatiere.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Aucune absence enregistrée.'),
                    )
                  : Column(
                      children: parMatiere.entries
                          .map(
                            (e) => ListTile(
                              dense: true,
                              leading: PastilleIcone(
                                Icons.menu_book_outlined,
                                taille: 34,
                              ),
                              title: Text(
                                e.key,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: ChipStatut(
                                '${e.value}',
                                couleur: scheme.primary,
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
            const SizedBox(height: 20),
            SectionTitre(
              'Détail',
              icone: Icons.list_alt_rounded,
              trailing: Text(
                '${list.length} absence(s)',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: MessageVide(
                  'Aucune absence enregistrée.',
                  icon: Icons.sentiment_satisfied_alt_rounded,
                  sousTitre: 'Vous êtes à jour dans vos présences.',
                ),
              )
            else
              ...list.map((a) {
                final justifiee = a.statut == StatutAbsence.justifie;
                final couleur = justifiee
                    ? couleurSucces(context)
                    : scheme.error;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              PastilleIcone(
                                justifiee
                                    ? Icons.verified_rounded
                                    : Icons.gpp_bad_rounded,
                                couleur: couleur,
                                taille: 38,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      a.matiereNom.isEmpty
                                          ? 'Matière'
                                          : a.matiereNom,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${dateFr(a.date)} · ${a.heureDebut}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              ChipStatut(
                                justifiee ? 'Justifiée' : 'Non justifiée',
                                couleur: couleur,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              ChipStatut(
                                'Saisie : ${modeLabel(a.mode)}',
                                couleur: scheme.primary,
                                icone: switch (a.mode) {
                                  ModeSaisie.ia => Icons.auto_awesome_rounded,
                                  ModeSaisie.vocal => Icons.mic_rounded,
                                  ModeSaisie.manuel =>
                                    Icons.edit_note_rounded,
                                },
                              ),
                              const Spacer(),
                              if (!justifiee)
                                TextButton.icon(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          NouvelleReclamationScreen(
                                            absence: a,
                                          ),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.feedback_outlined,
                                    size: 17,
                                  ),
                                  label: const Text('Réclamer'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final int valeur;
  final Color couleur;
  final IconData icone;
  const _MiniStat({
    required this.label,
    required this.valeur,
    required this.couleur,
    required this.icone,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: couleur.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 18, color: couleur),
          const SizedBox(height: 6),
          Text(
            '$valeur',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: couleur,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              height: 1.15,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _MesReclamationsTab extends StatelessWidget {
  const _MesReclamationsTab();
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final uid = app.session?.id ?? '';
    return StreamBuilder<List<Reclamation>>(
      stream: app.reclamations.observerPourEtudiant(uid),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: ErreurTexte('Erreur: ${snap.error}'));
        }
        if (!snap.hasData) return const Chargement();
        final list = snap.data!;
        if (list.isEmpty) {
          return const MessageVide(
            'Aucune réclamation.',
            icon: Icons.feedback_outlined,
            sousTitre: 'Appuyez sur « Réclamer » pour contester une absence.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final r = list[i];
            final Color c;
            switch (r.statut) {
              case StatutReclamation.acceptee:
                c = couleurSucces(context);
                break;
              case StatutReclamation.refusee:
                c = scheme.error;
                break;
              case StatutReclamation.enAttente:
                c = couleurAlerte(context);
                break;
            }
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PastilleIcone(
                          Icons.feedback_rounded,
                          couleur: c,
                          taille: 38,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.matiereNom.isEmpty
                                    ? 'Réclamation'
                                    : r.matiereNom,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Absence du ${dateFr(r.dateAbsence)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        ChipStatut(
                          statutReclamationLabel(r.statut),
                          couleur: c,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(r.message, style: const TextStyle(height: 1.35)),
                    if (r.reponseProf != null &&
                        r.reponseProf!.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Réponse du prof : ${r.reponseProf}',
                          style: const TextStyle(
                            fontStyle: FontStyle.italic,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
