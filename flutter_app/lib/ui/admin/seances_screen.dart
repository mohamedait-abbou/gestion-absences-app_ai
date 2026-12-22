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

  Future<DateTime?> _choisirDate(DateTime initiale) {
    return showDatePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
      initialDate: initiale,
    );
  }

  void _edit([Seance? s]) {
    final app = context.read<AppState>();
    String? matiereId = s?.matiereId;
    String? groupeId = s?.groupeId;
    DateTime date = s != null ? DateTime.tryParse(s.date) ?? _jour : _jour;
    final hDeb = TextEditingController(text: s?.heureDebut ?? '08:00');
    final hFin = TextEditingController(text: s?.heureFin ?? '10:00');
    int recur = 1;
    String? erreur;

    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) {
          final scheme = Theme.of(c).colorScheme;
          Future<void> choisirDate() async {
            final p = await showDatePicker(
              context: c,
              firstDate: DateTime(2024),
              lastDate: DateTime(2030),
              initialDate: date,
            );
            if (p != null) setS(() => date = p);
          }

          return AlertDialog(
            title: Text(s == null ? 'Nouvelle séance' : 'Modifier la séance'),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    StreamBuilder<List<Matiere>>(
                      stream: app.referentiel.observerMatieres(),
                      builder: (context, snap) {
                        final mats = snap.data ?? const <Matiere>[];
                        return DropdownButtonFormField<String?>(
                          value: matiereId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Matière',
                            prefixIcon: Icon(Icons.menu_book_outlined),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('— Sélectionner —'),
                            ),
                            ...mats.map(
                              (m) => DropdownMenuItem(
                                value: m.id,
                                child: Text(
                                  m.nom,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (v) => setS(() {
                            matiereId = v;
                            final m = mats.where((x) => x.id == v).toList();
                            if (m.isNotEmpty &&
                                m.first.groupeIds.length == 1) {
                              groupeId = m.first.groupeIds.first;
                            }
                          }),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    StreamBuilder<List<Groupe>>(
                      stream: app.referentiel.observerGroupes(),
                      builder: (context, snap) {
                        final groupes = snap.data ?? const <Groupe>[];
                        return DropdownButtonFormField<String?>(
                          value: groupeId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Groupe',
                            prefixIcon: Icon(Icons.class_outlined),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('— Sélectionner —'),
                            ),
                            ...groupes.map(
                              (g) => DropdownMenuItem(
                                value: g.id,
                                child: Text(g.nom),
                              ),
                            ),
                          ],
                          onChanged: (v) => setS(() => groupeId = v),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: choisirDate,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_month_outlined,
                              size: 20,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Date : ${dateFr(fmtDate(date))}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              'Changer',
                              style: TextStyle(
                                color: scheme.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: hDeb,
                            keyboardType: TextInputType.datetime,
                            decoration: const InputDecoration(
                              labelText: 'Début',
                              hintText: 'HH:mm',
                              prefixIcon: Icon(Icons.schedule_rounded),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: hFin,
                            keyboardType: TextInputType.datetime,
                            decoration: const InputDecoration(
                              labelText: 'Fin',
                              hintText: 'HH:mm',
                              prefixIcon: Icon(Icons.schedule_outlined),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (s == null) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Répéter chaque semaine pendant',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 104,
                            child: DropdownButtonFormField<int>(
                              value: recur,
                              isExpanded: true,
                              isDense: true,
                              decoration: const InputDecoration(isDense: true),
                              items: [1, 2, 3, 4, 6, 8, 12]
                                  .map(
                                    (n) => DropdownMenuItem(
                                      value: n,
                                      child: Text(
                                        n == 1 ? '1 sem.' : '$n sem.',
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) => setS(() => recur = v ?? 1),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (erreur != null) ...[
                      const SizedBox(height: 12),
                      ErreurTexte(erreur!),
                    ],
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
                  if (matiereId == null || groupeId == null) {
                    setS(
                      () => erreur = 'Matière et groupe sont obligatoires.',
                    );
                    return;
                  }
                  final heureOk = RegExp(
                    r'^([01]\d|2[0-3]):[0-5]\d$',
                  );
                  final debut = hDeb.text.trim();
                  final fin = hFin.text.trim();
                  if (!heureOk.hasMatch(debut) || !heureOk.hasMatch(fin)) {
                    setS(
                      () => erreur =
                          'Horaires invalides. Utilisez le format HH:mm (ex : 08:00).',
                    );
                    return;
                  }
                  if (fin.compareTo(debut) <= 0) {
                    setS(
                      () => erreur =
                          'L\'heure de fin doit être après l\'heure de début.',
                    );
                    return;
                  }
                  try {
                    final mats = await app.referentiel
                        .observerMatieres()
                        .first;
                    final groupes = await app.referentiel
                        .observerGroupes()
                        .first;
                    final matTrouvees = mats
                        .where((m) => m.id == matiereId)
                        .toList();
                    final grTrouves = groupes
                        .where((g) => g.id == groupeId)
                        .toList();
                    if (matTrouvees.isEmpty || grTrouves.isEmpty) {
                      setS(
                        () => erreur = 'Matière ou groupe introuvable.',
                      );
                      return;
                    }
                    final mat = matTrouvees.first;
                    final gr = grTrouves.first;
                    final profId = mat.profId ?? app.session?.id ?? '';
                    if (profId.isEmpty) {
                      setS(
                        () => erreur =
                            'La matière n\'a pas de professeur assigné.',
                      );
                      return;
                    }
                    if (s == null) {
                      if (recur <= 1) {
                        await app.seances.enregistrer(
                          matiereId: mat.id,
                          matiereNom: mat.nom,
                          groupeId: gr.id,
                          groupeNom: gr.nom,
                          profId: profId,
                          date: fmtDate(date),
                          heureDebut: debut,
                          heureFin: fin,
                        );
                      } else {
                        await app.seances.enregistrerRecurrence(
                          matiereId: mat.id,
                          matiereNom: mat.nom,
                          groupeId: gr.id,
                          groupeNom: gr.nom,
                          profId: profId,
                          dateDebut: date,
                          heureDebut: debut,
                          heureFin: fin,
                          nbSemaines: recur,
                        );
                      }
                    } else {
                      await app.seances.enregistrer(
                        id: s.id,
                        matiereId: mat.id,
                        matiereNom: mat.nom,
                        groupeId: gr.id,
                        groupeNom: gr.nom,
                        profId: profId,
                        date: fmtDate(date),
                        heureDebut: debut,
                        heureFin: fin,
                      );
                    }
                    if (c.mounted) Navigator.pop(c);
                  } catch (e) {
                    setS(() => erreur = 'Enregistrement impossible : $e');
                  }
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
    final dateStr = fmtDate(_jour);
    final aujourdhui = dateStr == fmtDate(DateTime.now());
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Column(
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Jour précédent',
                          icon: const Icon(Icons.chevron_left_rounded),
                          onPressed: () => setState(
                            () => _jour = _jour.subtract(
                              const Duration(days: 1),
                            ),
                          ),
                        ),
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () async {
                              final p = await _choisirDate(_jour);
                              if (p != null) setState(() => _jour = p);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Column(
                                children: [
                                  Text(
                                    dateFr(dateStr),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontSize: 16),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    aujourdhui
                                        ? 'Aujourd\'hui'
                                        : 'Touchez pour changer de date',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: aujourdhui
                                          ? scheme.primary
                                          : scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Jour suivant',
                          icon: const Icon(Icons.chevron_right_rounded),
                          onPressed: () => setState(
                            () => _jour = _jour.add(const Duration(days: 1)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!aujourdhui)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () =>
                          setState(() => _jour = DateTime.now()),
                      icon: const Icon(Icons.today_rounded, size: 17),
                      label: const Text('Revenir à aujourd\'hui'),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Seance>>(
              stream: app.seances.observerParDate(dateStr),
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(child: ErreurTexte('Erreur: ${snap.error}'));
                }
                if (!snap.hasData) return const Chargement();
                final list = snap.data!;
                if (list.isEmpty) {
                  return const MessageVide(
                    'Aucune séance pour ce jour.',
                    icon: Icons.event_busy_outlined,
                    sousTitre: 'Utilisez + pour planifier une séance.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final s = list[i];
                    return Card(
                      child: ListTile(
                        leading: PastilleIcone(
                          s.appelFait
                              ? Icons.check_circle_rounded
                              : Icons.schedule_rounded,
                          couleur: s.appelFait
                              ? couleurSucces(context)
                              : scheme.primary,
                        ),
                        title: Text(
                          '${s.matiereNom} · ${s.groupeNom}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: 2),
                            Text(
                              s.creneau,
                              style: TextStyle(
                                color: scheme.onSurfaceVariant,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),
                            ChipStatut(
                              s.appelFait ? 'Appel effectué' : 'Appel à faire',
                              couleur: s.appelFait
                                  ? couleurSucces(context)
                                  : couleurAlerte(context),
                              icone: s.appelFait
                                  ? Icons.check_rounded
                                  : Icons.pending_actions_rounded,
                            ),
                          ],
                        ),
                        trailing: IconButton(
                          tooltip: 'Supprimer',
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: scheme.error,
                          ),
                          onPressed: () => confirmer(
                            context,
                            titre: 'Supprimer la séance',
                            message: 'Supprimer cette séance ?',
                            destructif: true,
                            onOk: () => app.seances.supprimer(s.id),
                          ),
                        ),
                        onTap: () => _edit(s),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nouvelle séance'),
      ),
    );
  }
}
