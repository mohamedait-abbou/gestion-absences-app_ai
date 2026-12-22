import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../data/app_state.dart';
import '../../ia/face_recognition_service.dart';
import '../../ia/parametres_ia.dart';
import '../../models/models.dart';
import '../common.dart';

class EnregistrementVisageScreen extends StatefulWidget {
  final AppUser user;
  const EnregistrementVisageScreen({super.key, required this.user});
  @override
  State<EnregistrementVisageScreen> createState() =>
      _EnregistrementVisageScreenState();
}

class _EnregistrementVisageScreenState
    extends State<EnregistrementVisageScreen> {
  final _picker = ImagePicker();
  final _service = FaceRecognitionService();
  final List<File> _photos = [];
  bool _busy = false;
  String? _erreur;
  String? _info;

  @override
  void initState() {
    super.initState();
    _recupererPhotosPerdues();
  }

  /// Android peut tuer l'activité pendant la prise de photo (manque de
  /// mémoire). image_picker conserve alors le résultat : on le récupère ici.
  Future<void> _recupererPhotosPerdues() async {
    try {
      final lost = await _picker.retrieveLostData();
      final files = lost.files;
      if (!mounted || files == null || files.isEmpty) return;
      setState(() {
        for (final f in files) {
          if (_photos.length < ParametresIA.photosMax) {
            _photos.add(File(f.path));
          }
        }
      });
    } catch (_) {
      // Aucune donnée perdue : rien à faire.
    }
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  Future<void> _ajouterPhoto(ImageSource source) async {
    if (_busy) return;
    if (_photos.length >= ParametresIA.photosMax) {
      setState(() => _erreur = 'Maximum ${ParametresIA.photosMax} photos.');
      return;
    }
    // On limite la taille dès la sélection : une photo 50 MP ferait planter
    // ML Kit (OutOfMemoryError) lors de la conversion en NV21.
    final x = await _picker.pickImage(
      source: source,
      preferredCameraDevice: CameraDevice.front,
      maxWidth: ParametresIA.dimensionMaxPhoto.toDouble(),
      maxHeight: ParametresIA.dimensionMaxPhoto.toDouble(),
      imageQuality: 85,
    );
    if (x == null) return;
    if (!mounted) return;
    setState(() {
      _photos.add(File(x.path));
      _erreur = null;
    });
  }

  Future<void> _enregistrer() async {
    if (_photos.length < ParametresIA.photosMin) {
      setState(
        () => _erreur =
            'Ajoutez au moins ${ParametresIA.photosMin} photos : visage de face, '
            'yeux visibles, visage occupant au moins 20 % de la largeur.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _erreur = null;
      _info = null;
    });
    try {
      final errModel = await _service.verifierModele();
      if (errModel != null) {
        setState(() => _erreur = errModel);
        return;
      }

      final embeddings = <List<double>>[];
      for (var i = 0; i < _photos.length; i++) {
        setState(
          () => _info = 'Analyse de la photo ${i + 1}/${_photos.length}…',
        );
        final res = await _service.embeddingsEnregistrement(_photos[i]);
        if (!res.ok) {
          setState(() => _erreur = 'Photo ${i + 1} : ${res.erreur}');
          return;
        }
        embeddings.addAll(res.embeddings);
      }
      if (!mounted) return;
      final app = context.read<AppState>();
      final messenger = ScaffoldMessenger.of(context);
      final navigator = Navigator.of(context);
      await app.faces.enregistrerVisage(widget.user.id, embeddings);
      if (!mounted) return;
      // Les photos ne servent plus : on supprime les copies du cache local.
      for (final p in _photos) {
        try {
          await p.delete();
        } catch (_) {}
      }
      _photos.clear();
      messenger.showSnackBar(
        const SnackBar(content: Text('Visage enregistré et aligné.')),
      );
      navigator.pop();
    } catch (e) {
      if (mounted) setState(() => _erreur = 'Erreur : $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Enregistrer le visage')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: scheme.primaryContainer,
                    foregroundColor: scheme.onPrimaryContainer,
                    child: Text(
                      (u.prenom.isNotEmpty ? u.prenom[0] : '?')
                          .toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          u.nomComplet.isEmpty ? u.email : u.nomComplet,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Ajoutez ${ParametresIA.photosMin} à ${ParametresIA.photosMax} photos de face, '
                          'yeux visibles, bonne lumière.',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.3,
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
          if (u.visageEnregistre &&
              u.visageVersion < ParametresIA.versionVisage) ...[
            const SizedBox(height: 12),
            CarteInfo(
              'Ce visage a été enregistré avec l\'ancienne méthode (sans alignement des yeux). '
              'Ré-enregistrez-le pour que la reconnaissance fonctionne.',
              icon: Icons.warning_amber_rounded,
              couleur: couleurAlerte(context),
            ),
          ],
          const SizedBox(height: 18),
          SectionTitre(
            'Photos (${_photos.length}/${ParametresIA.photosMax})',
            icone: Icons.photo_camera_front_rounded,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < _photos.length; i++)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(
                        _photos[i],
                        width: 96,
                        height: 96,
                        fit: BoxFit.cover,
                        cacheWidth: 192,
                        cacheHeight: 192,
                      ),
                    ),
                    Positioned(
                      right: 4,
                      top: 4,
                      child: InkWell(
                        onTap: _busy
                            ? null
                            : () => setState(() => _photos.removeAt(i)),
                        borderRadius: BorderRadius.circular(99),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(4),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              if (_photos.length < ParametresIA.photosMax)
                SizedBox(
                  width: 96,
                  height: 96,
                  child: OutlinedButton(
                    onPressed: _busy ? null : _showPickSource,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Icon(Icons.add_a_photo_outlined),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _ajouterPhoto(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Caméra'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _ajouterPhoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Galerie'),
                ),
              ),
            ],
          ),
          if (_info != null) ...[
            const SizedBox(height: 12),
            CarteInfo(_info!, icon: Icons.hourglass_top_rounded),
          ],
          if (_erreur != null) ...[
            const SizedBox(height: 12),
            ErreurTexte(_erreur!),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _enregistrer,
            icon: _busy
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_rounded),
            label: Text(
              _busy ? 'Analyse en cours…' : 'Enregistrer le visage',
            ),
          ),
          const SizedBox(height: 16),
          const CarteInfo(
            'L\'IA aligne les deux yeux avant de calculer l\'empreinte (gabarit ArcFace). '
            'C\'est cet alignement qui rend la comparaison fiable.',
            icon: Icons.auto_awesome_rounded,
          ),
          const SizedBox(height: 10),
          const CarteInfo(
            'Confidentialité : les photos restent uniquement sur ce téléphone (cache privé de l\'application) '
            'et sont supprimées après l\'analyse. Seuls les vecteurs du visage sont envoyés à Firestore '
            '(users/{id}/prive/visage), jamais les photos.',
            icon: Icons.lock_outline_rounded,
          ),
        ],
      ),
    );
  }

  void _showPickSource() {
    showModalBottomSheet(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Prendre une photo'),
              onTap: () {
                Navigator.pop(c);
                _ajouterPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir dans la galerie'),
              onTap: () {
                Navigator.pop(c);
                _ajouterPhoto(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
