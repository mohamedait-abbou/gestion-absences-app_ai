import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Rect;
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';
import '../models/resultat_appel.dart';
import 'face_aligner.dart';
import 'face_embedder.dart';
import 'face_matcher.dart';
import 'parametres_ia.dart';

class ResultatPhoto {
  final img.Image? recadrage;
  final List<List<double>> embeddings;
  final String? erreur;
  const ResultatPhoto.ok(this.recadrage, this.embeddings) : erreur = null;
  const ResultatPhoto.err(this.erreur)
    : recadrage = null,
      embeddings = const [];
  bool get ok => erreur == null;
}

/// Moteur IA (détection ML Kit + embedding TFLite + matching cosinus).
class FaceRecognitionService {
  final FaceEmbedder _embedder = FaceEmbedder();
  FaceDetector? _detector;
  bool _loaded = false;

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    await _embedder.charger();
    // Mode précis : l'alignement des yeux dépend de landmarks fiables.
    _detector = FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.accurate,
        minFaceSize: ParametresIA.tailleMinVisage,
        enableLandmarks: true,
      ),
    );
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
      final faces = await _detector!.processImage(input);
      if (faces.isEmpty) {
        return const ResultatPhoto.err(
          'Aucun visage détecté. Rapprochez-vous et améliorez l\'éclairage.',
        );
      }
      final largeurMin =
          oriented.width * ParametresIA.tailleMinVisageEnregistrement;
      final grands = faces
          .where((f) => f.boundingBox.width >= largeurMin)
          .toList();
      if (grands.isEmpty) {
        return const ResultatPhoto.err(
          'Visage trop petit sur la photo. Rapprochez-vous : le visage doit occuper au moins 20 % de la largeur.',
        );
      }
      if (grands.length > 1) {
        return const ResultatPhoto.err(
          'Plusieurs visages détectés : un seul étudiant doit être dans le cadre.',
        );
      }
      final visage = grands.first;
      final yaw = visage.headEulerAngleY?.abs() ?? 0;
      final roll = visage.headEulerAngleZ?.abs() ?? 0;
      final pitch = visage.headEulerAngleX?.abs() ?? 0;
      if (yaw > ParametresIA.angleMaxYaw ||
          roll > ParametresIA.angleMaxRoll ||
          pitch > ParametresIA.angleMaxPitch) {
        return const ResultatPhoto.err(
          'Visage trop incliné ou de profil. Prenez une photo de face, les deux yeux visibles.',
        );
      }
      final crop = _recadrerVisage(
        oriented,
        visage,
        _embedder.tailleEntree,
        exigerAlignement: true,
      );
      if (crop == null) {
        return const ResultatPhoto.err(
          'Impossible d\'aligner le visage : les deux yeux doivent être visibles et le visage de face.',
        );
      }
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
    final fichier = File(
      '${tmp.path}/visage_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    await fichier.writeAsBytes(
      img.encodeJpg(decoded, quality: 88),
      flush: true,
    );
    return (fichier, decoded);
  }

  /// Recadre et aligne le visage sur le gabarit MobileFaceNet.
  ///
  /// Si les deux yeux sont détectés, on applique une rotation + mise à
  /// l'échelle pour les placer aux positions canoniques. Sinon, on utilise un
  /// recadrage rectangulaire de secours (vidéo uniquement).
  img.Image? _recadrerVisage(
    img.Image source,
    Face face,
    int taille, {
    bool exigerAlignement = false,
  }) {
    final gauche = face.landmarks[FaceLandmarkType.leftEye];
    final droit = face.landmarks[FaceLandmarkType.rightEye];
    if (gauche != null && droit != null) {
      final aligne = FaceAligner.aligner(
        source: source,
        oeilGauche: math.Point<double>(
          gauche.position.x.toDouble(),
          gauche.position.y.toDouble(),
        ),
        oeilDroit: math.Point<double>(
          droit.position.x.toDouble(),
          droit.position.y.toDouble(),
        ),
        taille: taille,
      );
      if (aligne != null) return aligne;
    }
    if (exigerAlignement) return null;
    return _recadrerBoite(source, face.boundingBox, taille);
  }

  img.Image _recadrerBoite(
    img.Image source,
    Rect bb,
    int taille, {
    double marge = 0.15,
  }) {
    final cote = (math.max(bb.width, bb.height) * (1 + 2 * marge)).round();
    final cx = bb.center.dx;
    final cy = bb.center.dy;
    var left = (cx - cote / 2).round();
    var top = (cy - cote / 2).round();
    var right = left + cote;
    var bottom = top + cote;
    // clamp
    if (left < 0) {
      right -= left;
      left = 0;
    }
    if (top < 0) {
      bottom -= top;
      top = 0;
    }
    if (right > source.width) {
      left -= (right - source.width);
      right = source.width;
    }
    if (bottom > source.height) {
      top -= (bottom - source.height);
      bottom = source.height;
    }
    left = left.clamp(0, source.width - 1);
    top = top.clamp(0, source.height - 1);
    right = right.clamp(left + 1, source.width);
    bottom = bottom.clamp(top + 1, source.height);
    final w = right - left;
    final h = bottom - top;
    final crop = img.copyCrop(source, x: left, y: top, width: w, height: h);
    return img.copyResizeCropSquare(
      crop,
      size: taille,
      interpolation: img.Interpolation.linear,
    );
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

    // Défensif : d'anciennes galeries peuvent contenir des vecteurs non
    // normalisés. On normalise avant de comparer.
    final galerieNormale = <String, List<List<double>>>{
      for (final e in galerie.entries)
        e.key: e.value.map(normaliser).toList(growable: false),
    };
    final total =
        (ParametresIA.dureeVideoSecondes * ParametresIA.imagesParSeconde);
    debugPrint(
      '[IA] analyse: ${etudiantIds.length} étudiant(s), '
      '${galerieNormale.length} galerie(s), $total frame(s)',
    );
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
      if (decoded == null) {
        try {
          await file.delete();
        } catch (_) {}
        progression?.call((i + 1) / total);
        continue;
      }
      final oriented = img.bakeOrientation(decoded);

      final input = InputImage.fromFilePath(thumbPath);
      final faces = await _detector!.processImage(input);
      final minW = oriented.width * ParametresIA.tailleMinVisage;
      final filtered = faces.where((f) => f.boundingBox.width >= minW).toList();

      final recadrages = <img.Image>[];
      final vecteurs = <List<double>>[];
      final taillesVisages = <int>[];
      for (final f in filtered) {
        final crop = _recadrerVisage(oriented, f, _embedder.tailleEntree);
        if (crop == null) continue;
        recadrages.add(crop);
        taillesVisages.add(f.boundingBox.width.toInt());
        vecteurs.add(_embedder.embedding(crop));
      }

      final (retenus, meilleurs) = FaceMatcher.associer(
        vecteurs,
        galerieNormale,
        ParametresIA.seuilSimilarite,
        marge: ParametresIA.margeSimilarite,
      );
      for (var j = 0; j < vecteurs.length; j++) {
        final c = retenus[j];
        if (c != null) {
          imagesParEtudiant.putIfAbsent(c.etudiantId, () => <int>{}).add(i);
          scoreMax[c.etudiantId] = math.max(
            scoreMax[c.etudiantId] ?? 0.0,
            c.score,
          );
        } else {
          _regrouperInconnu(
            inconnus,
            vecteurs[j],
            recadrages[j],
            taillesVisages[j],
            i,
            meilleurs[j]?.etudiantId,
          );
        }
      }

      if (kDebugMode && vecteurs.isNotEmpty) {
        final details = <String>[];
        for (var j = 0; j < vecteurs.length; j++) {
          final m = meilleurs[j];
          if (m == null) {
            details.add('?');
          } else {
            final retenu = retenus[j] != null ? '✓' : '✗';
            details.add(
              '${m.etudiantId.substring(0, math.min(8, m.etudiantId.length))}'
              '=${m.score.toStringAsFixed(2)}$retenu',
            );
          }
        }
        debugPrint(
          '[IA] frame $i: ${vecteurs.length} visage(s) ${details.join(', ')}',
        );
      }

      try {
        await file.delete();
      } catch (_) {}
      progression?.call((i + 1) / total);
    }

    final presents =
        imagesParEtudiant.entries
            .where((e) => e.value.length >= ParametresIA.imagesMinPresence)
            .map(
              (e) => EtudiantReconnu(
                etudiantId: e.key,
                nbImages: e.value.length,
                scoreMax: scoreMax[e.key] ?? 0.0,
              ),
            )
            .toList()
          ..sort((a, b) => b.nbImages.compareTo(a.nbImages));
    final idsPresents = presents.map((p) => p.etudiantId).toSet();

    if (kDebugMode) {
      final details = presents
          .map(
            (p) =>
                '${p.etudiantId.substring(0, math.min(8, p.etudiantId.length))}'
                '(${p.nbImages} img, max=${p.scoreMax.toStringAsFixed(2)})',
          )
          .join(', ');
      debugPrint(
        '[IA] terminé: $nbImages frame(s), ${presents.length} présent(s) [$details], '
        '${inconnus.length} groupe(s) inconnu(s)',
      );
    }

    final visagesInconnus =
        inconnus
            .where((g) => g.images.length >= ParametresIA.imagesMinInconnu)
            .toList()
          ..sort((a, b) => b.images.length.compareTo(a.images.length));

    final inconnusOut = <VisageInconnu>[];
    for (final g in visagesInconnus) {
      final png = Uint8List.fromList(img.encodePng(g.recadrage, level: 6));
      // suggestion = le plus fréquent parmi les meilleurs matchs sous le seuil
      String? suggestion;
      if (g.suggestions.isNotEmpty) {
        final best = g.suggestions.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final cand = best.first.key;
        if (!idsPresents.contains(cand)) suggestion = cand;
      }
      inconnusOut.add(
        VisageInconnu(
          id: const Uuid().v4(),
          recadragePng: png,
          nbImages: g.images.length,
          suggestionEtudiantId: suggestion,
        ),
      );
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

  void _regrouperInconnu(
    List<_GroupeInconnu> groupes,
    List<double> v,
    img.Image recadrage,
    int taille,
    int imageIndex,
    String? suggestion,
  ) {
    _GroupeInconnu? proche;
    var bestSim = -1.0;
    for (final g in groupes) {
      final s = FaceMatcher.similarite(g.representant, v);
      if (s > bestSim) {
        bestSim = s;
        proche = g;
      }
    }
    final _GroupeInconnu g;
    if (proche != null && bestSim >= ParametresIA.seuilRegroupementInconnus) {
      g = proche;
    } else {
      g = _GroupeInconnu(v, recadrage, taille);
      groupes.add(g);
    }
    g.images.add(imageIndex);
    if (suggestion != null) {
      g.suggestions[suggestion] = (g.suggestions[suggestion] ?? 0) + 1;
    }
    if (taille > g.taille) {
      g.recadrage = recadrage;
      g.taille = taille;
      g.representant = v;
    }
  }

  Future<void> dispose() async {
    await _detector?.close();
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
