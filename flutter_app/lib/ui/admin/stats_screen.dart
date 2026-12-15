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
    return StreamBuilder<List<Absence>>(
      stream: app.absences.observerToutes(),
      builder: (context, absSnap) {
        if (absSnap.hasError) return ErreurTexte('Erreur: ${absSnap.error}');
        if (!absSnap.hasData) return const Chargement();
        final absences = absSnap.data!;
        return StreamBuilder<List<AppUser>>(
          stream: app.users.observerTous(),
          builder: (context, userSnap) {
            final users = userSnap.data ?? const <AppUser>[];
            final etudiants = users.where((u) => u.role == Role.etudiant).toList();
            final totalAbs = absences.length;
            final nonJust = absences.where((a) => a.statut == StatutAbsence.absent).length;
            final just = absences.where((a) => a.statut == StatutAbsence.justifie).length;

            // par matière
            final parMatiere = <String, int>{};
            for (final a in absences) {
              final k = a.matiereNom.isEmpty ? a.matiereId : a.matiereNom;
              parMatiere[k] = (parMatiere[k] ?? 0) + 1;
            }
            final matEntries = parMatiere.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

            // top étudiants (non justifiées)
            final parEtudiant = <String, int>{};
            for (final a in absences.where((a) => a.statut == StatutAbsence.absent)) {
              parEtudiant[a.etudiantId] = (parEtudiant[a.etudiantId] ?? 0) + 1;
            }
            final top = parEtudiant.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
            String nomEtudiant(String id) {
              final u = etudiants.where((e) => e.id == id).toList();
              if (u.isEmpty) return id;
              return u.first.nomComplet.isEmpty ? u.first.email : u.first.nomComplet;
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Wrap(spacing: 12, runSpacing: 12, children: [
                  _StatCard(label: 'Étudiants', value: '${etudiants.length}', icon: Icons.people),
                  _StatCard(label: 'Absences (total)', value: '$totalAbs', icon: Icons.event_busy),
                  _StatCard(label: 'Non justifiées', value: '$nonJust', icon: Icons.warning_amber, color: Colors.orange),
                  _StatCard(label: 'Justifiées', value: '$just', icon: Icons.verified, color: Colors.green),
                ]),
                const SizedBox(height: 20),
                Text('Absences par matière', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (matEntries.isEmpty) const Text('Aucune donnée.')
                else ...matEntries.take(10).map((e) => ListTile(
                      dense: true,
                      leading: const Icon(Icons.menu_book_outlined),
                      title: Text(e.key),
                      trailing: Text('${e.value}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    )),
                const SizedBox(height: 16),
                Text('Étudiants avec le plus d\'absences non justifiées', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (top.isEmpty) const Text('Aucune donnée.')
                else ...top.take(10).map((e) => ListTile(
                      dense: true,
                      leading: CircleAvatar(radius: 14, child: Text('${e.value}')),
                      title: Text(nomEtudiant(e.key)),
                      subtitle: e.value >= 5 ? const Text('Seuil atteint (>= 5)', style: TextStyle(color: Colors.red)) : null,
                      trailing: Text('${e.value}'),
                    )),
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
  final Color? color;
  const _StatCard({required this.label, required this.value, required this.icon, this.color});
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: 160,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: c),
            const SizedBox(height: 8),
            Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            Text(label, style: const TextStyle(fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}
