import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../models/models.dart';
import '../common.dart';

class NouvelleReclamationScreen extends StatefulWidget {
  final Absence? absence;
  const NouvelleReclamationScreen({super.key, this.absence});
  @override
  State<NouvelleReclamationScreen> createState() =>
      _NouvelleReclamationScreenState();
}

class _NouvelleReclamationScreenState
    extends State<NouvelleReclamationScreen> {
  Absence? _selected;
  final _message = TextEditingController();
  File? _justif;
  bool _sending = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _selected = widget.absence;
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _pickJustif() async {
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (x != null && mounted) setState(() => _justif = File(x.path));
  }

  Future<void> _send() async {
    final a = _selected;
    if (a == null) {
      setState(() => _erreur = 'Choisissez une absence.');
      return;
    }
    if (_message.text.trim().isEmpty) {
      setState(() => _erreur = 'Le message est obligatoire.');
      return;
    }
    setState(() {
      _sending = true;
      _erreur = null;
    });
    final app = context.read<AppState>();
    try {
      await app.reclamations.creer(
        absence: a,
        etudiantNom: app.session?.nomComplet ?? '',
        message: _message.text,
        justificatif: _justif,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Réclamation envoyée.')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _erreur = 'Erreur: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final uid = app.session?.id ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Nouvelle réclamation')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          const SectionTitre(
            'Absence concernée',
            icone: Icons.event_busy_rounded,
          ),
          const SizedBox(height: 10),
          if (widget.absence != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Row(
                  children: [
                    PastilleIcone(
                      Icons.event_busy_rounded,
                      couleur: scheme.error,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.absence!.matiereNom,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Absence du ${dateFr(widget.absence!.date)} ${widget.absence!.heureDebut}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            StreamBuilder<List<Absence>>(
              stream: app.absences.observerPourEtudiant(uid),
              builder: (context, snap) {
                final list = (snap.data ?? [])
                    .where((a) => a.statut == StatutAbsence.absent)
                    .toList();
                if (snap.hasData && list.isEmpty) {
                  return const CarteInfo(
                    'Aucune absence non justifiée à réclamer.',
                    icon: Icons.check_circle_outline_rounded,
                  );
                }
                return DropdownButtonFormField<String>(
                  value: _selected?.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Sélectionner l\'absence',
                    prefixIcon: Icon(Icons.event_busy_outlined),
                  ),
                  items: list
                      .map(
                        (a) => DropdownMenuItem(
                          value: a.id,
                          child: Text(
                            '${a.matiereNom} · ${dateFr(a.date)} ${a.heureDebut}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    final m = list.where((a) => a.id == v).toList();
                    setState(() => _selected = m.isEmpty ? null : m.first);
                  },
                );
              },
            ),
          const SizedBox(height: 18),
          const SectionTitre(
            'Explication',
            icone: Icons.edit_note_rounded,
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: TextField(
                controller: _message,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText:
                      'Expliquez pourquoi cette absence doit être justifiée…',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const SectionTitre(
            'Justificatif (optionnel)',
            icone: Icons.attach_file_rounded,
          ),
          const SizedBox(height: 10),
          if (_justif != null) ...[
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ClipRRect(
                    child: Image.file(
                      _justif!,
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        height: 80,
                        alignment: Alignment.center,
                        color: scheme.surfaceContainerHigh,
                        child: const Text('Aperçu indisponible'),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: couleurSucces(context),
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _justif!.path.split('/').last,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Retirer',
                          icon: Icon(
                            Icons.close_rounded,
                            color: scheme.error,
                            size: 20,
                          ),
                          onPressed: () => setState(() => _justif = null),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            onPressed: _pickJustif,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(
              _justif == null
                  ? 'Ajouter un justificatif (photo)'
                  : 'Changer la photo',
            ),
          ),
          if (_erreur != null) ...[
            const SizedBox(height: 14),
            ErreurTexte(_erreur!),
          ],
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _sending ? null : _send,
            icon: _sending
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_rounded),
            label: Text(
              _sending ? 'Envoi en cours…' : 'Envoyer la réclamation',
            ),
          ),
        ],
      ),
    );
  }
}
