import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_absences/ia/face_aligner.dart';
import 'package:image/image.dart' as img;

void main() {
  test('aligne les deux yeux sur le gabarit ArcFace', () {
    final source = img.Image(width: 200, height: 200);
    img.fill(source, color: img.ColorRgb8(0, 0, 0));
    const gauche = math.Point<double>(70, 90);
    const droit = math.Point<double>(130, 90);
    img.fillCircle(
      source,
      x: gauche.x.toInt(),
      y: gauche.y.toInt(),
      radius: 6,
      color: img.ColorRgb8(255, 255, 255),
    );
    img.fillCircle(
      source,
      x: droit.x.toInt(),
      y: droit.y.toInt(),
      radius: 6,
      color: img.ColorRgb8(255, 255, 255),
    );

    final resultat = FaceAligner.aligner(
      source: source,
      oeilGauche: gauche,
      oeilDroit: droit,
      taille: 112,
    );
    expect(resultat, isNotNull);
    expect(resultat!.width, 112);
    expect(resultat.height, 112);

    final points = <math.Point<double>>[];
    for (var y = 0; y < resultat.height; y++) {
      for (var x = 0; x < resultat.width; x++) {
        final p = resultat.getPixel(x, y);
        if (p.r > 200 && p.g > 200 && p.b > 200) {
          points.add(math.Point<double>(x.toDouble(), y.toDouble()));
        }
      }
    }
    expect(points, isNotEmpty);

    final gaucheSortie = points.where((p) => p.x < 56).toList();
    final droitSortie = points.where((p) => p.x >= 56).toList();
    expect(gaucheSortie, isNotEmpty);
    expect(droitSortie, isNotEmpty);

    double moyenne(Iterable<math.Point<double>> ps, bool x) =>
        ps.map((p) => x ? p.x : p.y).reduce((a, b) => a + b) / ps.length;

    final g = math.Point<double>(
      moyenne(gaucheSortie, true),
      moyenne(gaucheSortie, false),
    );
    final d = math.Point<double>(
      moyenne(droitSortie, true),
      moyenne(droitSortie, false),
    );
    double distance(math.Point<double> a, math.Point<double> b) =>
        math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.y - b.y, 2));
    expect(distance(g, const math.Point<double>(38.3, 51.7)), lessThan(7));
    expect(distance(d, const math.Point<double>(73.5, 51.5)), lessThan(7));
  });

  test('refuse un visage dont les yeux sont confondus', () {
    final source = img.Image(width: 200, height: 200);
    final resultat = FaceAligner.aligner(
      source: source,
      oeilGauche: const math.Point<double>(80, 90),
      oeilDroit: const math.Point<double>(82, 90),
      taille: 112,
    );
    expect(resultat, isNull);
  });
}
