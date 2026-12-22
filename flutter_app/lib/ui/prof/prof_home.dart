import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../models/models.dart';
import '../common.dart';
import 'appel_screen.dart';

class ProfHomeScreen extends StatefulWidget {
  const ProfHomeScreen({super.key});
  @override
  State<ProfHomeScreen> createState() => _ProfHomeScreenState();
}

class _ProfHomeScreenState extends State<ProfHomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const _SeancesDuJourTab(),
      const _HistoriqueTab(),
      const _ReclamationsProfTab(),
    ];
    final titres = ['Séances du jour', 'Historique', 'Réclamations'];
    return Scaffold(
      appBar: appBarAvecDeconnexion(
        context,
        'Espace professeur',
        sousTitre: titres[_index],
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today_rounded),
            label: 'Séances',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_rounded),
            selectedIcon: Icon(Icons.history_toggle_off_rounded),
            label: 'Historique',
          ),
          NavigationDestination(
            icon: Icon(Icons.inbox_outlined),
            selectedIcon: Icon(Icons.inbox_rounded),
            label: 'Réclamations',
          ),
        ],
      ),
    );
  }
}

class _SeancesDuJourTab extends StatelessWidget {
  const _SeancesDuJourTab();
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final profId = app.session?.id ?? '';
    final today = fmtDate(DateTime.now());
    return StreamBuilder<List<Seance>>(
      stream: app.seances.observerPourProf(profId, today),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: ErreurTexte('Erreur: ${snap.error}'));
        }
        if (!snap.hasData) return const Chargement();
        final list = snap.data!;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            Row(
              children: [
                PastilleIcone(
                  Icons.calendar_today_rounded,
                  taille: 42,
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aujourd\'hui',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      dateFr(today),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                if (list.isNotEmpty)
                  ChipStatut(
                    '${list.length} séance(s)',
                    couleur: scheme.primary,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (list.isEmpty)
              const SizedBox(
                height: 300,
                child: MessageVide(
                  'Aucune séance aujourd\'hui.',
                  icon: Icons.event_available_rounded,
                  sousTitre:
                      'Vos séances planifiées par l\'administration apparaîtront ici.',
                ),
              )
            else
              ...list.map((s) => _carteSeance(context, s)),
          ],
        );
      },
    );
  }

  Widget _carteSeance(BuildContext context, Seance s) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PastilleIcone(
                    Icons.menu_book_rounded,
                    couleur: scheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${s.matiereNom} · ${s.groupeNom}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 15,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              s.creneau,
                              style: TextStyle(
                                fontSize: 13,
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ChipStatut(
                    s.appelFait ? 'Appel effectué' : 'Appel à faire',
                    couleur: s.appelFait
                        ? couleurSucces(context)
                        : couleurAlerte(context),
                    icone: s.appelFait
                        ? Icons.check_circle_rounded
                        : Icons.pending_actions_rounded,
                  ),
                  const Spacer(),
                  FilledButton.tonalIcon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AppelScreen(seance: s),
                      ),
                    ),
                    icon: Icon(
                      s.appelFait
                          ? Icons.visibility_outlined
                          : Icons.how_to_reg_rounded,
                      size: 18,
                    ),
                    label: Text(s.appelFait ? 'Revoir' : 'Faire l\'appel'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoriqueTab extends StatelessWidget {
  const _HistoriqueTab();
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final profId = app.session?.id ?? '';
    // Absences du prof (toutes dates). Requête simple, tri côté Dart : pas d'index.
    return StreamBuilder<List<Absence>>(
      stream: app.absences.observerPourProf(profId),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: ErreurTexte('Erreur: ${snap.error}'));
        }
        if (!snap.hasData) return const Chargement();
        final list = snap.data!;
        if (list.isEmpty) {
          return const MessageVide(
            'Aucun historique.',
            icon: Icons.history_rounded,
            sousTitre: 'Les appels que vous validez apparaîtront ici.',
          );
        }
        // Grouper par seanceId
        final bySeance = <String, List<Absence>>{};
        for (final a in list) {
          bySeance.putIfAbsent(a.seanceId, () => []).add(a);
        }
        final entries = bySeance.entries.toList()
          ..sort((a, b) => (b.value.first.date).compareTo(a.value.first.date));
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          itemCount: entries.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final abs = entries[i].value;
            final a0 = abs.first;
            final noms = abs
                .map((e) => e.etudiantNom)
                .where((n) => n.isNotEmpty)
                .take(4)
                .join(', ');
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PastilleIcone(
                      Icons.event_note_rounded,
                      couleur: scheme.secondary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${a0.matiereNom} · ${dateFr(a0.date)}',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            a0.heureDebut.isEmpty
                                ? 'Horaire non précisé'
                                : a0.heureDebut,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${abs.length} absent(s)${noms.isEmpty ? '' : ' : $noms'}${abs.length > 4 ? '…' : ''}',
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSurfaceVariant,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChipStatut(
                      '${abs.length}',
                      couleur: scheme.error,
                      icone: Icons.person_off_rounded,
                    ),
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

class _ReclamationsProfTab extends StatelessWidget {
  const _ReclamationsProfTab();
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final profId = app.session?.id ?? '';
    return StreamBuilder<List<Reclamation>>(
      stream: app.reclamations.observerPourProf(profId),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: ErreurTexte('Erreur: ${snap.error}'));
        }
        if (!snap.hasData) return const Chargement();
        final list = snap.data!;
        if (list.isEmpty) {
          return const MessageVide(
            'Aucune réclamation.',
            icon: Icons.inbox_rounded,
            sousTitre: 'Les demandes de justification des étudiants arriveront ici.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, i) => _carteReclamation(context, list[i]),
        );
      },
    );
  }

  Widget _carteReclamation(BuildContext context, Reclamation r) {
    final scheme = Theme.of(context).colorScheme;
    final couleurStatut = switch (r.statut) {
      StatutReclamation.acceptee => couleurSucces(context),
      StatutReclamation.refusee => scheme.error,
      StatutReclamation.enAttente => couleurAlerte(context),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  child: Text(
                    (r.etudiantNom.isNotEmpty ? r.etudiantNom[0] : '?')
                        .toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.etudiantNom.isEmpty
                            ? 'Étudiant'
                            : r.etudiantNom,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        '${r.matiereNom} · absence du ${dateFr(r.dateAbsence)}',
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
                  couleur: couleurStatut,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(r.message, style: const TextStyle(height: 1.35)),
            if (r.justificatifUrl != null &&
                r.justificatifUrl!.isNotEmpty) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => showDialog(
                    context: context,
                    builder: (_) => Dialog(
                      insetPadding: const EdgeInsets.all(16),
                      child: InteractiveViewer(
                        child: Image.network(
                          r.justificatifUrl!,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'Impossible de charger le justificatif.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  child: Image.network(
                    r.justificatifUrl!,
                    height: 130,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 72,
                      alignment: Alignment.center,
                      color: scheme.surfaceContainerHigh,
                      child: Text(
                        'Justificatif (image indisponible)',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (r.statut == StatutReclamation.enAttente) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: Icon(
                        Icons.close_rounded,
                        color: scheme.error,
                        size: 18,
                      ),
                      label: Text(
                        'Refuser',
                        style: TextStyle(color: scheme.error),
                      ),
                      onPressed: () => _repondre(context, r, false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Accepter'),
                      onPressed: () => _repondre(context, r, true),
                    ),
                  ),
                ],
              ),
            ] else if (r.reponseProf != null &&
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
                  'Votre réponse : ${r.reponseProf}',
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
  }

  void _repondre(BuildContext context, Reclamation r, bool accepter) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          accepter ? 'Accepter la réclamation' : 'Refuser la réclamation',
        ),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Commentaire (optionnel)',
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () async {
              await context.read<AppState>().reclamations.repondre(
                reclamation: r,
                accepter: accepter,
                commentaire: ctrl.text,
              );
              if (c.mounted) Navigator.pop(c);
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
  }
}
