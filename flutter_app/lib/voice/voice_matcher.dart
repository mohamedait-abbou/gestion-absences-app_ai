import 'dart:math' as math;

import '../models/models.dart';
import 'text_normalizer.dart';

/// Un étudiant candidat avec son score de ressemblance (0 à 1).
class VoiceCandidat {
  final AppUser etudiant;
  final double score;

  const VoiceCandidat(this.etudiant, this.score);

  int get pourcentage => (score * 100).round();
}

/// Résultat de l'analyse d'une phrase dictée.
class VoiceResultat {
  final String texte;
  final bool? absent; // true = absent, false = présent, null = non précisé
  final List<VoiceCandidat> candidats;

  const VoiceResultat({
    required this.texte,
    required this.absent,
    required this.candidats,
  });

  VoiceCandidat? get meilleur => candidats.isEmpty ? null : candidats.first;

  VoiceCandidat? get deuxieme => candidats.length < 2 ? null : candidats[1];

  /// Deux étudiants se ressemblent trop : il faut demander au professeur.
  bool get ambigu {
    final m = meilleur;
    final d = deuxieme;
    if (m == null || d == null) return false;
    if (m.score < VoiceMatcher.seuilSuggestion) return false;
    return d.score >= VoiceMatcher.seuilSuggestion &&
        (m.score - d.score) < VoiceMatcher.margeMin;
  }

  /// Le meilleur candidat est fiable et sans ambiguïté.
  bool get sur =>
      meilleur != null &&
      meilleur!.score >= VoiceMatcher.seuilConfiance &&
      !ambigu;
}

/// Compare le texte dicté aux étudiants du groupe.
///
/// L'objectif n'est pas de remplacer le professeur : on propose le meilleur
/// candidat avec un score, et l'interface demande toujours une confirmation.
class VoiceMatcher {
  VoiceMatcher._();

  /// Score minimal pour proposer un étudiant.
  static const double seuilSuggestion = 0.60;

  /// Score à partir duquel on considère le match comme fiable.
  static const double seuilConfiance = 0.75;

  /// Écart minimal entre le 1er et le 2e candidat.
  static const double margeMin = 0.10;

  static VoiceResultat analyser(String texte, List<AppUser> etudiants) {
    final absent = TextNormalizer.statut(texte);
    final mots = TextNormalizer.tokens(
      texte,
    ).where((mot) => !TextNormalizer.estMotIgnore(mot)).toList();

    final candidats = <VoiceCandidat>[];
    if (mots.isNotEmpty) {
      for (final etudiant in etudiants) {
        final score = _score(mots, etudiant);
        if (score >= 0.45) candidats.add(VoiceCandidat(etudiant, score));
      }
    }
    candidats.sort((a, b) => b.score.compareTo(a.score));
    return VoiceResultat(
      texte: texte,
      absent: absent,
      candidats: candidats.take(4).toList(),
    );
  }

  static double _score(List<String> entree, AppUser etudiant) {
    final prenom = TextNormalizer.normaliser(etudiant.prenom);
    final nom = TextNormalizer.normaliser(etudiant.nom);
    final complet = [prenom, nom].where((m) => m.isNotEmpty).join(' ');
    final inverse = [nom, prenom].where((m) => m.isNotEmpty).join(' ');
    final phrase = entree.join(' ');
    var meilleur = 0.0;

    if (complet.isNotEmpty && _contientSequence(entree, complet.split(' '))) {
      meilleur = 1;
    }
    if (inverse.isNotEmpty && _contientSequence(entree, inverse.split(' '))) {
      meilleur = 1;
    }
    if (complet.isNotEmpty) {
      meilleur = math.max(meilleur, _similarite(phrase, complet));
    }
    if (inverse.isNotEmpty) {
      meilleur = math.max(meilleur, _similarite(phrase, inverse));
    }

    final morceaux = [prenom, nom].where((m) => m.isNotEmpty).toList();
    if (morceaux.isNotEmpty) {
      var somme = 0.0;
      for (final morceau in morceaux) {
        var meilleurMot = 0.0;
        for (final mot in entree) {
          meilleurMot = math.max(meilleurMot, _similarite(mot, morceau));
        }
        somme += meilleurMot;
      }
      meilleur = math.max(meilleur, somme / morceaux.length);
    }

    // Prénom ou nom seul, exactement reconnu.
    for (final morceau in morceaux) {
      if (entree.contains(morceau)) {
        meilleur = math.max(meilleur, 0.92);
      }
    }

    return meilleur.clamp(0.0, 1.0);
  }

  static bool _contientSequence(List<String> entree, List<String> cible) {
    if (cible.isEmpty || cible.length > entree.length) return false;
    for (var i = 0; i <= entree.length - cible.length; i++) {
      var identique = true;
      for (var j = 0; j < cible.length; j++) {
        if (entree[i + j] != cible[j]) {
          identique = false;
          break;
        }
      }
      if (identique) return true;
    }
    return false;
  }

  /// Similarité entre deux chaînes : 1 = identiques, 0 = très différentes.
  static double _similarite(String a, String b) {
    if (a.isEmpty || b.isEmpty) return 0;
    if (a == b) return 1;
    final distance = _levenshtein(a, b);
    final longueurMax = math.max(a.length, b.length);
    return (1 - distance / longueurMax).clamp(0.0, 1.0);
  }

  static int _levenshtein(String a, String b) {
    final precedente = List<int>.generate(b.length + 1, (i) => i);
    final courante = List<int>.filled(b.length + 1, 0);
    for (var i = 1; i <= a.length; i++) {
      courante[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cout = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        courante[j] = math.min(
          math.min(courante[j - 1] + 1, precedente[j] + 1),
          precedente[j - 1] + cout,
        );
      }
      for (var j = 0; j <= b.length; j++) {
        precedente[j] = courante[j];
      }
    }
    return precedente[b.length];
  }
}
