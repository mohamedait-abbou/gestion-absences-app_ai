import 'dart:math' as math;

import 'package:image/image.dart' as img;

/// Alignement du visage sur un gabarit de type ArcFace (112 x 112).
///
/// Les embeddings MobileFaceNet ne sont fiables que si les visages sont
/// alignés : les deux yeux doivent tomber aux mêmes positions dans l'image
/// d'entrée. Un simple recadrage rectangulaire autour du visage ne suffit pas
/// (le modèle devient alors sensible à la pose, à la rotation et au cadrage).
class FaceAligner {
  /// Positions canoniques des yeux pour une image de [taille] x [taille].
  /// Valeurs issues du gabarit ArcFace 112 x 112.
  static const double _oeilGaucheX = 0.3419;
  static const double _oeilGaucheY = 0.4616;
  static const double _oeilDroitX = 0.6565;
  static const double _oeilDroitY = 0.4598;

  /// Aligne [source] pour que les deux yeux tombent sur le gabarit.
  ///
  /// [oeilGauche] et [oeilDroit] sont les coordonnées dans [source]. Les deux
  /// points sont triés par abscisse : le nom "gauche/droit" de ML Kit suit le
  /// sujet, pas l'image.
  ///
  /// Retourne `null` si les yeux sont trop proches (visage de profil, détection
  /// peu fiable) : l'appelant doit alors utiliser un recadrage de secours.
  static img.Image? aligner({
    required img.Image source,
    required math.Point<num> oeilGauche,
    required math.Point<num> oeilDroit,
    required int taille,
  }) {
    if (taille <= 0) return null;

    final p1 = oeilGauche.x <= oeilDroit.x ? oeilGauche : oeilDroit;
    final p2 = oeilGauche.x <= oeilDroit.x ? oeilDroit : oeilGauche;

    final dx = p2.x.toDouble() - p1.x.toDouble();
    final dy = p2.y.toDouble() - p1.y.toDouble();
    final distance = math.sqrt(dx * dx + dy * dy);
    if (distance < 6) return null;

    final q1x = taille * _oeilGaucheX;
    final q1y = taille * _oeilGaucheY;
    final q2x = taille * _oeilDroitX;
    final q2y = taille * _oeilDroitY;
    final distanceCible = math.sqrt(
      (q2x - q1x) * (q2x - q1x) + (q2y - q1y) * (q2y - q1y),
    );
    final echelle = distanceCible / distance;

    final angle = math.atan2(q2y - q1y, q2x - q1x) - math.atan2(dy, dx);
    final cosA = math.cos(angle);
    final sinA = math.sin(angle);

    // Transformation inverse : pixel de sortie -> coordonnée dans la source.
    img.Point inverse(num x, num y) {
      final vx = x - q1x;
      final vy = y - q1y;
      final rx = (vx * cosA + vy * sinA) / echelle;
      final ry = (-vx * sinA + vy * cosA) / echelle;
      return img.Point(rx + p1.x, ry + p1.y);
    }

    final sortie = img.Image(width: taille, height: taille);
    return img.copyRectify(
      source,
      topLeft: inverse(0, 0),
      topRight: inverse(taille - 1, 0),
      bottomLeft: inverse(0, taille - 1),
      bottomRight: inverse(taille - 1, taille - 1),
      interpolation: img.Interpolation.linear,
      toImage: sortie,
    );
  }
}
