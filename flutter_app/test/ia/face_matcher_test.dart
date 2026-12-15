import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_absences/ia/face_matcher.dart';

void main() {
  test('la similarité cosinus vaut 1 pour deux vecteurs identiques', () {
    final v = normaliser([1.0, 2.0, 3.0]);
    expect(FaceMatcher.similarite(v, v), closeTo(1.0, 1e-9));
  });

  test('la marge rejette un match trop proche du deuxième étudiant', () {
    final visage = normaliser([1.0, 0.0]);
    final galerie = {
      'A': [
        normaliser([1.0, 0.0]),
      ],
      'B': [
        normaliser([0.97, 0.24]),
      ],
    };
    final (sansMarge, _) = FaceMatcher.associer([visage], galerie, 0.55);
    expect(sansMarge.first?.etudiantId, 'A');

    final (avecMarge, _) = FaceMatcher.associer(
      [visage],
      galerie,
      0.55,
      marge: 0.05,
    );
    expect(avecMarge.first, isNull);
  });

  test('un étudiant ne peut être retenu qu\'une fois par image', () {
    final visage = normaliser([1.0, 0.0]);
    final galerie = {
      'A': [
        normaliser([1.0, 0.0]),
      ],
    };
    final (retenus, _) = FaceMatcher.associer([visage, visage], galerie, 0.55);
    expect(retenus.whereType<Candidat>().length, 1);
    expect(retenus.first?.etudiantId, 'A');
  });
}
