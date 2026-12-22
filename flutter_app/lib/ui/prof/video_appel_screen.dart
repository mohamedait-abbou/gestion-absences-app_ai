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
    if (x == null || !mounted) return;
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
      _info = 'Préparation…';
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
      setState(() => _info = 'Chargement des visages enregistrés…');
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
        if (!mounted || continuer != true) return;
      }
      setState(
        () => _info =
            'Analyse de la vidéo… (${galerie.length}/${etudiantIds.length} visages à jour)',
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
            'Analyse terminée : ${resultat.presents.length} présent(s), ${resultat.absents.length} absent(s).',
          ),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _erreur = 'Erreur analyse : $e');
    } finally {
      if (mounted) {
        setState(() {
          _running = false;
          _info = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Appel par vidéo (IA)')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PastilleIcone(Icons.videocam_rounded, taille: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${widget.seance.matiereNom} · ${widget.seance.groupeNom}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${dateFr(widget.seance.date)} · ${widget.seance.creneau}',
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
          ),
          const SizedBox(height: 14),
          const CarteInfo(
            'Filmez la classe pendant ~10 secondes. Pour de meilleurs résultats : visages de face, '
            'pas trop petits, lumière uniforme, évitez le contre-jour. '
            'L\'analyse se fait sur le téléphone (hors ligne). Vous pourrez corriger le résultat avant validation.',
            icon: Icons.tips_and_updates_rounded,
          ),
          const SizedBox(height: 18),
          const SectionTitre(
            'Choisir la vidéo',
            icone: Icons.movie_creation_outlined,
          ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            onPressed: _running
                ? null
                : () => _pickVideo(ImageSource.camera),
            icon: const Icon(Icons.videocam_rounded),
            label: const Text('Enregistrer une vidéo'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _running
                ? null
                : () => _pickVideo(ImageSource.gallery),
            icon: const Icon(Icons.video_library_outlined),
            label: const Text('Choisir depuis la galerie'),
          ),
          if (_video != null) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    PastilleIcone(
                      Icons.check_circle_rounded,
                      couleur: couleurSucces(context),
                      taille: 38,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Vidéo sélectionnée',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            _video!.path.split('/').last,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_running) ...[
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _info ??
                                'Analyse en cours… ${(_progress * 100).toStringAsFixed(0)} %',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: _progress == 0 ? null : _progress,
                        minHeight: 7,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_erreur != null) ...[
            const SizedBox(height: 14),
            ErreurTexte(_erreur!),
          ],
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _running ? null : _analyser,
            icon: _running
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome_rounded),
            label: Text(
              _running ? 'Analyse en cours…' : 'Analyser la vidéo',
            ),
          ),
          const SizedBox(height: 18),
          CarteInfo(
            'Les visages doivent avoir été enregistrés avec la version actuelle (alignement des yeux). '
            'Un visage marqué « à ré-enregistrer » ne sera pas reconnu.',
            icon: Icons.warning_amber_rounded,
            couleur: couleurAlerte(context),
          ),
          const SizedBox(height: 10),
          const CarteInfo(
            'Le fichier du modèle mobilefacenet.tflite doit être dans flutter_app/assets/. '
            'Sinon, l\'appel manuel reste disponible.',
            icon: Icons.memory_rounded,
          ),
        ],
      ),
    );
  }
}
