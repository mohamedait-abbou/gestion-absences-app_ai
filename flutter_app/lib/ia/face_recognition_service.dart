import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Rect;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';
import '../models/resultat_appel.dart';
import 'face_embedder.dart';
import 'face_matcher.dart';
import 'parametres_ia.dart';

class ResultatPhoto {
  final img.Image? recadrage;
  final List<List<double>> embeddings;
  final String? erreur;
  const ResultatPhoto.ok(this.recadrage, this.embeddings) : erreur = null;
  const ResultatPhoto.err(this.erreur) : recadrage = null, embeddings = const [];
  bool get ok => erreur == null;
}

/// Moteur IA (détection ML Kit + embedding TFLite + matching cosinus).
class FaceRecognitionService {
  final FaceEmbedder _embedder = FaceEmbedder();
  FaceDetector? _detectorFast;
  FaceDetector? _detectorAccurate;
  bool _loaded = false;

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    await _embedder.charger();
    _detectorFast = FaceDetector(options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.fast,
      minFaceSize: ParametresIA.tailleMinVisage,
    ));
    _detectorAccurate = FaceDetector(options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      minFaceSize: 0.15,
    ));
    _loaded = true;
  }

  Future<String?> verifierModele() async {
    try {
      await _ensureLoaded();
      return null;
    } catch (e) {
      return 'Modèle ${ParametresIA.fichierModele} introuvable ou invalide. Placez mobilefacenet.tflite dans flutter_app/assets/. Détail: $e';
    }
  }

  /// Une photo d'enregistrement -> 2 vecteurs : visage + miroir.
  ///
  /// La photo est d'abord réduite (côté max [ParametresIA.dimensionMaxPhoto])
  /// puis ré-encodée dans un JPEG temporaire. C'est ce petit fichier qui est
  /// envoyé à ML Kit : une photo pleine résolution (50 MP) provoquerait un
  /// OutOfMemoryError dans la conversion NV21 de ML Kit.
  Future<ResultatPhoto> embeddingsEnregistrement(File photoFile) async {
    File? temporaire;
    try {
      await _ensureLoaded();
      final preparee = await _preparerImage(photoFile);
      temporaire = preparee.$1;
      final oriented = preparee.$2;

      final input = InputImage.fromFilePath(temporaire.path);
      final faces = await _detectorAccurate!.processImage(input);
      if (faces.isEmpty) {
        return const ResultatPhoto.err('Aucun visage détecté. Rapprochez-vous et améliorez l\'éclairage.');
      }
      if (faces.length > 1) {
        return const ResultatPhoto.err('Plusieurs visages détectés : un seul étudiant doit être dans le cadre.');
      }
      final crop = _recadrer(oriented, faces.first.boundingBox, _embedder.tailleEntree);
      final miroir = img.flipHorizontal(crop.clone());
      final e1 = _embedder.embedding(crop);
      final e2 = _embedder.embedding(miroir);
      return ResultatPhoto.ok(crop, [e1, e2]);
    } catch (e) {
      return ResultatPhoto.err('Erreur analyse: $e');
    } finally {
      if (temporaire != null) {
        try {
          await temporaire.delete();
        } catch (_) {}
      }
    }
  }

  /// Décode, redresse (EXIF), réduit et ré-encode la photo dans un fichier
  /// temporaire adapté à ML Kit. Retourne (fichier temporaire, image redressée).
  Future<(File, img.Image)> _preparerImage(File source) async {
    final bytes = await source.readAsBytes();
    var decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw const FormatException('Image illisible.');
    }
    decoded = img.bakeOrientation(decoded);

    final plusGrandCote = math.max(decoded.width, decoded.height);
    if (plusGrandCote > ParametresIA.dimensionMaxPhoto) {
      final echelle = ParametresIA.dimensionMaxPhoto / plusGrandCote;
      decoded = img.copyResize(
        decoded,
        width: math.max(1, (decoded.width * echelle).round()),
        height: math.max(1, (decoded.height * echelle).round()),
        interpolation: img.Interpolation.average,
      );
    }

    final tmp = await getTemporaryDirectory();
    final fichier = File('${tmp.path}/visage_${DateTime.now().microsecondsSinceEpoch}.jpg');
    await fichier.writeAsBytes(img.encodeJpg(decoded, quality: 88), flush: true);
    return (fichier, decoded);
  }

  img.Image _recadrer(img.Image source, Rect bb, int taille, {double marge = 0.15}) {
    final cote = (math.max(bb.width, bb.height) * (1 + 2 * marge)).round();
    final cx = bb.center.dx;
    final cy = bb.center.dy;
    var left = (cx - cote / 2).round();
    var top = (cy - cote / 2).round();
    var right = left + cote;
    var bottom = top + cote;
    // clamp
    if (left < 0) { right -= left; left = 0; }
    if (top < 0) { bottom -= top; top = 0; }
    if (right > source.width) { left -= (right - source.width); right = source.width; }
    if (bottom > source.height) { top -= (bottom - source.height); bottom = source.height; }
    left = left.clamp(0, source.width - 1);
    top = top.clamp(0, source.height - 1);
    right = right.clamp(left + 1, source.width);
    bottom = bottom.clamp(top + 1, source.height);
    final w = right - left;
    final h = bottom - top;
    final crop = img.copyCrop(source, x: left, y: top, width: w, height: h);
    return img.copyResizeCropSquare(crop, size: taille, interpolation: img.Interpolation.linear);
  }

  /// Analyse une vidéo : extrait des frames, détecte, embed, match.
  Future<ResultatAppel> analyserVideo({
    required File video,
    required String seanceId,
    required List<String> etudiantIds,
    required Map<String, List<List<double>>> galerie,
    void Function(double progress)? progression,
  }) async {
    await _ensureLoaded();
    final tmp = await getTemporaryDirectory();
    final imagesParEtudiant = <String, Set<int>>{};
    final scoreMax = <String, double>{};
    final inconnus = <_GroupeInconnu>[];
    var nbImages = 0;

    final total = (ParametresIA.dureeVideoSecondes * ParametresIA.imagesParSeconde);
    for (var i = 0; i < total; i++) {
      final timeMs = (i * 1000 / ParametresIA.imagesParSeconde).round();
      final thumbPath = await VideoThumbnail.thumbnailFile(
        video: video.path,
        thumbnailPath: tmp.path,
        imageFormat: ImageFormat.JPEG,
        timeMs: timeMs,
        maxWidth: ParametresIA.largeurMaxImage,
        quality: 85,
      );
      if (thumbPath == null) {
        progression?.call((i + 1) / total);
        continue;
      }
      final file = File(thumbPath);
      nbImages++;
      final bytes = await file.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) { try { await file.delete(); } catch (_) {} progression?.call((i + 1) / total); continue; }
      final oriented = img.bakeOrientation(decoded);

      final input = InputImage.fromFilePath(thumbPath);
      final faces = await _detectorFast!.processImage(input);
      final minW = oriented.width * ParametresIA.tailleMinVisage;
      final filtered = faces.where((f) => f.boundingBox.width >= minW).toList();

      final recadrages = <img.Image>[];
      final vecteurs = <List<double>>[];
      for (final f in filtered) {
        final crop = _recadrer(oriented, f.boundingBox, _embedder.tailleEntree);
        recadrages.add(crop);
        vecteurs.add(_embedder.embedding(crop));
      }

      final (retenus, meilleurs) = FaceMatcher.associer(vecteurs, galerie, ParametresIA.seuilSimilarite);
      for (var j = 0; j < vecteurs.length; j++) {
        final c = retenus[j];
        if (c != null) {
          imagesParEtudiant.putIfAbsent(c.etudiantId, () => <int>{}).add(i);
          scoreMax[c.etudiantId] = math.max(scoreMax[c.etudiantId] ?? 0.0, c.score);
        } else {
          _regrouperInconnu(inconnus, vecteurs[j], recadrages[j], filtered[j].boundingBox.width.toInt(), i, meilleurs[j]?.etudiantId);
        }
      }

      try { await file.delete(); } catch (_) {}
      progression?.call((i + 1) / total);
    }

    final presents = imagesParEtudiant.entries
        .where((e) => e.value.length >= ParametresIA.imagesMinPresence)
        .map((e) => EtudiantReconnu(etudiantId: e.key, nbImages: e.value.length, scoreMax: scoreMax[e.key] ?? 0.0))
        .toList()
      ..sort((a, b) => b.nbImages.compareTo(a.nbImages));
    final idsPresents = presents.map((p) => p.etudiantId).toSet();

    final visagesInconnus = inconnus
        .where((g) => g.images.length >= ParametresIA.imagesMinInconnu)
        .toList()
      ..sort((a, b) => b.images.length.compareTo(a.images.length));

    final inconnusOut = <VisageInconnu>[];
    for (final g in visagesInconnus) {
      final png = Uint8List.fromList(img.encodePng(g.recadrage, level: 6));
      // suggestion = le plus fréquent parmi les meilleurs matchs sous le seuil
      String? suggestion;
      if (g.suggestions.isNotEmpty) {
        final best = g.suggestions.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
        final cand = best.first.key;
        if (!idsPresents.contains(cand)) suggestion = cand;
      }
      inconnusOut.add(VisageInconnu(
        id: const Uuid().v4(),
        recadragePng: png,
        nbImages: g.images.length,
        suggestionEtudiantId: suggestion,
      ));
    }

    return ResultatAppel(
      seanceId: seanceId,
      mode: ModeSaisie.ia,
      presents: presents,
      absents: etudiantIds.where((id) => !idsPresents.contains(id)).toList(),
      visagesInconnus: inconnusOut,
      imagesAnalysees: nbImages,
    );
  }

  void _regrouperInconnu(List<_GroupeInconnu> groupes, List<double> v, img.Image recadrage, int taille, int imageIndex, String? suggestion) {
    _GroupeInconnu? proche;
    var bestSim = -1.0;
    for (final g in groupes) {
      final s = FaceMatcher.similarite(g.representant, v);
      if (s > bestSim) { bestSim = s; proche = g; }
    }
    final _GroupeInconnu g;
    if (proche != null && bestSim >= ParametresIA.seuilRegroupementInconnus) {
      g = proche;
    } else {
      g = _GroupeInconnu(v, recadrage, taille);
      groupes.add(g);
    }
    g.images.add(imageIndex);
    if (suggestion != null) g.suggestions[suggestion] = (g.suggestions[suggestion] ?? 0) + 1;
    if (taille > g.taille) { g.recadrage = recadrage; g.taille = taille; g.representant = v; }
  }

  Future<void> dispose() async {
    await _detectorFast?.close();
    await _detectorAccurate?.close();
    _embedder.fermer();
  }
}

class _GroupeInconnu {
  List<double> representant;
  img.Image recadrage;
  int taille;
  final Set<int> images = <int>{};
  final Map<String, int> suggestions = <String, int>{};
  _GroupeInconnu(this.representant, this.recadrage, this.taille);
}
