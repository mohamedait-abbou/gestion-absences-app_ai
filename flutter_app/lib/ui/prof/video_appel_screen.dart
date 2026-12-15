import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../ia/face_recognition_service.dart';
import '../../models/models.dart';
import '../common.dart';

class VideoAppelScreen extends StatefulWidget {
  final Seance seance;
  final List<AppUser> etudiants;
  const VideoAppelScreen({
    super.key,
    required this.seance,
    required this.etudiants,
  });
  @override
  State<VideoAppelScreen> createState() => _VideoAppelScreenState();
}

class _VideoAppelScreenState extends State<VideoAppelScreen> {
  final _picker = ImagePicker();
  final _service = FaceRecognitionService();
  File? _video;
  bool _running = false;
  double _progress = 0;
  String? _erreur;
  String? _info;

  @override
  void initState() {
    super.initState();
    _recupererVideoPerdue();
  }

  /// Android peut tuer l'activité pendant l'enregistrement vidéo.
  /// image_picker permet de récupérer le fichier perdu ici.
  Future<void> _recupererVideoPerdue() async {
    try {
      final lost = await _picker.retrieveLostData();
      final files = lost.files;
      if (!mounted || files == null || files.isEmpty) return;
      setState(() {
        _video = File(files.first.path);
        _erreur = null;
        _info = null;
      });
    } catch (_) {
      // Aucune donnée perdue.
    }
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  Future<void> _pickVideo(ImageSource source) async {
    final x = await _picker.pickVideo(
      source: source,
      maxDuration: const Duration(seconds: 15),
    );
    if (x == null) return;
    setState(() {
      _video = File(x.path);
      _erreur = null;
      _info = null;
    });
  }

  Future<void> _analyser() async {
    final video = _video;
    if (video == null) {
      setState(() => _erreur = 'Choisissez ou enregistrez une vidéo.');
      return;
    }
    setState(() {
      _running = true;
      _erreur = null;
      _info = 'Préparation...';
      _progress = 0;
    });
    final app = context.read<AppState>();
    try {
      final errModel = await _service.verifierModele();
      if (errModel != null) {
        setState(() => _erreur = errModel);
        return;
      }

      final etudiantIds = widget.etudiants.map((e) => e.id).toList();
      setState(() => _info = 'Chargement des visages enregistrés...');
      final galerie = await app.faces.galeriePourEtudiants(etudiantIds);
      if (!mounted) return;
      if (galerie.isEmpty) {
        setState(
          () => _erreur =
              'Aucun visage à jour pour ce groupe. Ré-enregistrez les visages (admin → compte → visage), ou utilisez l\'appel manuel.',
        );
        return;
      }
      final sansVisage = etudiantIds
          .where((id) => !galerie.containsKey(id))
          .toSet();
      if (sansVisage.isNotEmpty) {
        final noms = widget.etudiants
            .where((e) => sansVisage.contains(e.id))
            .map((e) => e.nomComplet.isEmpty ? e.email : e.nomComplet)
            .join(', ');
        final continuer = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Visages manquants'),
            content: Text(
              '${sansVisage.length} étudiant(s) n\'ont pas de visage à jour :\n$noms\n\n'
              'Ils seront marqués absents par l\'IA. Vous pourrez les corriger manuellement '
              'ou ré-enregistrer leur visage avant l\'appel.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Continuer'),
              ),
            ],
          ),
        );
        if (continuer != true) return;
      }
      setState(
        () => _info =
            'Analyse de la vidéo... (${galerie.length}/${etudiantIds.length} visages à jour)',
      );
      final resultat = await _service.analyserVideo(
        video: video,
        seanceId: widget.seance.id,
        etudiantIds: etudiantIds,
        galerie: galerie,
        progression: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      app.setResultatAppel(resultat);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Analyse terminée: ${resultat.presents.length} présent(s), ${resultat.absents.length} absent(s).',
          ),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      setState(() => _erreur = 'Erreur analyse: $e');
    } finally {
      if (mounted)
        setState(() {
          _running = false;
          _info = null;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Appel par vidéo (IA)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Séance: ${widget.seance.matiereNom} · ${widget.seance.groupeNom}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          const Text(
            'Filmez la classe pendant ~10 secondes. Pour de meilleurs résultats : visages de face, '
            'pas trop petits, lumière uniforme, évitez le contre-jour. '
            'L\'analyse se fait sur le téléphone (hors ligne). Vous pourrez corriger le résultat avant validation.',
          ),
          const SizedBox(height: 4),
          const Text(
            'Les visages doivent avoir été enregistrés avec la version actuelle (alignement des yeux). '
            'Un visage marqué « à ré-enregistrer » ne sera pas reconnu.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _running
                    ? null
                    : () => _pickVideo(ImageSource.camera),
                icon: const Icon(Icons.videocam),
                label: const Text('Filmer'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _running
                    ? null
                    : () => _pickVideo(ImageSource.gallery),
                icon: const Icon(Icons.video_library),
                label: const Text('Choisir une vidéo'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_video != null)
            Text(
              'Vidéo : ${_video!.path.split('/').last}',
              style: const TextStyle(fontSize: 12),
            ),
          const SizedBox(height: 12),
          if (_running) ...[
            LinearProgressIndicator(value: _progress == 0 ? null : _progress),
            const SizedBox(height: 8),
            Text(
              _info ??
                  'Analyse en cours... ${(_progress * 100).toStringAsFixed(0)}%',
            ),
          ],
          if (_erreur != null) ErreurTexte(_erreur!),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _running ? null : _analyser,
            icon: _running
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome),
            label: Text(_running ? 'Analyse en cours...' : 'Analyser la vidéo'),
          ),
          const SizedBox(height: 16),
          const Text(
            'Note : le fichier du modèle mobilefacenet.tflite doit être dans flutter_app/assets/. '
            'Sinon, l\'appel manuel reste disponible.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
