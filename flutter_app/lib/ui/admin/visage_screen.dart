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
          if (_photos.length < ParametresIA.photosMax)
            _photos.add(File(f.path));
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
          () => _info = 'Analyse de la photo ${i + 1}/${_photos.length}...',
        );
        final res = await _service.embeddingsEnregistrement(_photos[i]);
        if (!res.ok) {
          setState(() => _erreur = 'Photo ${i + 1}: ${res.erreur}');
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
      setState(() => _erreur = 'Erreur: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Enregistrer le visage')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              child: Text(
                (u.prenom.isNotEmpty ? u.prenom[0] : '?').toUpperCase(),
              ),
            ),
            title: Text(u.nomComplet.isEmpty ? u.email : u.nomComplet),
            subtitle: Text(
              'Ajoutez ${ParametresIA.photosMin}-${ParametresIA.photosMax} photos de face, '
              'yeux visibles, bonne lumière.',
            ),
          ),
          if (u.visageEnregistre &&
              u.visageVersion < ParametresIA.versionVisage) ...[
            const SizedBox(height: 4),
            const Text(
              'Ce visage a été enregistré avec l\'ancienne méthode (sans alignement des yeux). '
              'Ré-enregistrez-le pour que la reconnaissance fonctionne.',
              style: TextStyle(color: Colors.orange),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < _photos.length; i++)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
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
                      right: 0,
                      top: 0,
                      child: InkWell(
                        onTap: _busy
                            ? null
                            : () => setState(() => _photos.removeAt(i)),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(2),
                          child: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 16,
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
                    onPressed: _busy ? null : () => _showPickSource(),
                    child: const Icon(Icons.add_a_photo),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _ajouterPhoto(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Caméra'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _ajouterPhoto(ImageSource.gallery),
                icon: const Icon(Icons.photo),
                label: const Text('Galerie'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_info != null) Text(_info!),
          if (_erreur != null) ErreurTexte(_erreur!),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : _enregistrer,
            icon: _busy
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save),
            label: Text(_busy ? 'Analyse...' : 'Enregistrer le visage'),
          ),
          const SizedBox(height: 12),
          const Text(
            'L\'IA aligne les deux yeux avant de calculer l\'empreinte (gabarit ArcFace). '
            'C\'est cet alignement qui rend la comparaison fiable.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          const Text(
            'Confidentialité : les photos restent uniquement sur ce téléphone (cache privé de l\'application) '
            'et sont supprimées après l\'analyse. Seuls les vecteurs du visage sont envoyés à Firestore '
            '(users/{id}/prive/visage), jamais les photos.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  void _showPickSource() {
    showModalBottomSheet(
      context: context,
      builder: (c) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Caméra'),
              onTap: () {
                Navigator.pop(c);
                _ajouterPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo),
              title: const Text('Galerie'),
              onTap: () {
                Navigator.pop(c);
                _ajouterPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }
}
