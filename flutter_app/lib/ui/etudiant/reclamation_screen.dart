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
  State<NouvelleReclamationScreen> createState() => _NouvelleReclamationScreenState();
}

class _NouvelleReclamationScreenState extends State<NouvelleReclamationScreen> {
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
  void dispose() { _message.dispose(); super.dispose(); }

  Future<void> _pickJustif() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (x != null) setState(() => _justif = File(x.path));
  }

  Future<void> _send() async {
    final a = _selected;
    if (a == null) { setState(() => _erreur = 'Choisissez une absence.'); return; }
    if (_message.text.trim().isEmpty) { setState(() => _erreur = 'Le message est obligatoire.'); return; }
    setState(() { _sending = true; _erreur = null; });
    final app = context.read<AppState>();
    try {
      await app.reclamations.creer(
        absence: a,
        etudiantNom: app.session?.nomComplet ?? '',
        message: _message.text,
        justificatif: _justif,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Réclamation envoyée.')));
      Navigator.pop(context);
    } catch (e) {
      setState(() => _erreur = 'Erreur: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final uid = app.session?.id ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Nouvelle réclamation')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.absence != null)
            Card(child: ListTile(
              leading: const Icon(Icons.event_busy),
              title: Text(widget.absence!.matiereNom),
              subtitle: Text('Absence du ${dateFr(widget.absence!.date)} ${widget.absence!.heureDebut}'),
            ))
          else
            StreamBuilder<List<Absence>>(
              stream: app.absences.observerPourEtudiant(uid),
              builder: (context, snap) {
                final list = (snap.data ?? []).where((a) => a.statut == StatutAbsence.absent).toList();
                return DropdownButtonFormField<String>(
                  value: _selected?.id,
                  decoration: const InputDecoration(labelText: 'Absence concernée'),
                  items: list.map((a) => DropdownMenuItem(value: a.id, child: Text('${a.matiereNom} · ${dateFr(a.date)} ${a.heureDebut}', overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (v) {
                    final m = list.where((a) => a.id == v).toList();
                    setState(() => _selected = m.isEmpty ? null : m.first);
                  },
                );
              },
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _message,
            maxLines: 5,
            decoration: const InputDecoration(labelText: 'Message / justification', alignLabelWithHint: true),
          ),
          const SizedBox(height: 12),
          Row(children: [
            OutlinedButton.icon(onPressed: _pickJustif, icon: const Icon(Icons.attach_file), label: const Text('Ajouter un justificatif (photo)')),
            const SizedBox(width: 8),
            if (_justif != null) const Icon(Icons.check_circle, color: Colors.green),
          ]),
          if (_justif != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Fichier : ${_justif!.path.split('/').last}', style: const TextStyle(fontSize: 12))),
          const SizedBox(height: 8),
          if (_erreur != null) ErreurTexte(_erreur!),
          const SizedBox(height: 12),
          FilledButton(onPressed: _sending ? null : _send, child: Padding(
            padding: const EdgeInsets.all(12),
            child: _sending ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Envoyer la réclamation'),
          )),
        ],
      ),
    );
  }
}
