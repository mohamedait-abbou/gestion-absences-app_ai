import 'dart:math';

/// Comparaison des visages par similarité cosinus (étape 3 phase 2).
/// Embeddings normalisés => cosinus = produit scalaire.
class Candidat {
  final int visageIndex;
  final String etudiantId;
  final double score;
  const Candidat(this.visageIndex, this.etudiantId, this.score);
}

class FaceMatcher {
  static double similarite(List<double> a, List<double> b) {
    if (a.length != b.length) {
      throw ArgumentError('Dimensions différentes : ${a.length} vs ${b.length} (modèle changé ?)');
    }
    var s = 0.0;
    for (var i = 0; i < a.length; i++) {
      s += a[i] * b[i];
    }
    return s;
  }

  static double meilleureSimilarite(List<double> visage, List<List<double>> vecteurs) {
    if (vecteurs.isEmpty) return -1;
    var best = -1.0;
    for (final v in vecteurs) {
      final sc = similarite(visage, v);
      if (sc > best) best = sc;
    }
    return best;
  }

  /// Associe les visages d'UNE image aux étudiants du groupe (affectation gloutonne).
  /// Retourne (retenusParVisage, meilleurParVisage) indexés par visage.
  static (List<Candidat?>, List<Candidat?>) associer(
    List<List<double>> visages,
    Map<String, List<List<double>>> galerie,
    double seuil,
  ) {
    final toutes = <Candidat>[];
    final meilleurParVisage = List<Candidat?>.filled(visages.length, null);
    for (var i = 0; i < visages.length; i++) {
      final v = visages[i];
      galerie.forEach((id, vecteurs) {
        final c = Candidat(i, id, meilleureSimilarite(v, vecteurs));
        toutes.add(c);
        final cur = meilleurParVisage[i];
        if (cur == null || c.score > cur.score) meilleurParVisage[i] = c;
      });
    }
    final retenus = List<Candidat?>.filled(visages.length, null);
    final etudiantsPris = <String>{};
    final eligibles = toutes.where((c) => c.score >= seuil).toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    for (final c in eligibles) {
      if (retenus[c.visageIndex] == null && !etudiantsPris.contains(c.etudiantId)) {
        retenus[c.visageIndex] = c;
        etudiantsPris.add(c.etudiantId);
      }
    }
    return (retenus, meilleurParVisage);
  }
}

List<double> normaliser(List<double> v) {
  var somme = 0.0;
  for (final x in v) {
    somme += x * x;
  }
  final norme = sqrt(somme);
  final d = norme > 0 ? norme : 1.0;
  return v.map((x) => x / d).toList();
}
