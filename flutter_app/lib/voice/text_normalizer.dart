/// Normalisation du texte issu de la reconnaissance vocale.
///
/// Le moteur STT renvoie des phrases avec des accents, une casse variable et
/// de la ponctuation. Pour comparer aux noms des étudiants, on ramène tout à
/// une forme simple : minuscules, sans accents, sans ponctuation.
class TextNormalizer {
  TextNormalizer._();

  static const Map<String, String> _accents = {
    'à': 'a',
    'á': 'a',
    'â': 'a',
    'ä': 'a',
    'ã': 'a',
    'å': 'a',
    'ç': 'c',
    'è': 'e',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'ì': 'i',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'ñ': 'n',
    'ò': 'o',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ù': 'u',
    'ú': 'u',
    'û': 'u',
    'ü': 'u',
    'ý': 'y',
    'ÿ': 'y',
    'œ': 'oe',
    'æ': 'ae',
  };

  /// Mots qui indiquent une absence.
  static const Set<String> _motsAbsent = {
    'absent',
    'absente',
    'absents',
    'absentes',
    'absence',
  };

  /// Mots qui indiquent une présence.
  static const Set<String> _motsPresent = {
    'present',
    'presente',
    'presents',
    'presentes',
  };

  /// Mots ignorés lors de la comparaison aux noms (verbes, articles, etc.).
  static const Set<String> _motsIgnores = {
    'absent',
    'absente',
    'absents',
    'absentes',
    'present',
    'presente',
    'presents',
    'presentes',
    'est',
    'sont',
    'le',
    'la',
    'les',
    'un',
    'une',
    'des',
    'de',
    'du',
    'et',
    'ou',
    'marque',
    'marquer',
    'marquez',
    'met',
    'mettre',
    'comme',
    'svp',
    'stp',
    'merci',
    'aujourd',
    'hui',
    'cours',
    'seance',
    'appel',
    'fait',
    'faire',
    'tout',
    'tous',
    'toutes',
    'monde',
    'il',
    'elle',
    'ils',
    'elles',
    'au',
    'aux',
    'en',
    'dans',
    'pour',
    'par',
    'avec',
    'sur',
  };

  /// Retourne le texte en minuscules, sans accents ni ponctuation.
  static String normaliser(String texte) {
    final buffer = StringBuffer();
    for (final rune in texte.toLowerCase().runes) {
      final caractere = String.fromCharCode(rune);
      buffer.write(_accents[caractere] ?? caractere);
    }
    return buffer.toString().replaceAll(RegExp(r"[^a-z0-9]+"), ' ').trim();
  }

  /// Découpe le texte normalisé en mots.
  static List<String> tokens(String texte) {
    final normalise = normaliser(texte);
    if (normalise.isEmpty) return const [];
    return normalise.split(' ').where((mot) => mot.isNotEmpty).toList();
  }

  /// Indique si le texte exprime une absence (`true`), une présence (`false`)
  /// ou ne précise rien (`null`, présence par défaut).
  static bool? statut(String texte) {
    final normalise = normaliser(texte);
    if (normalise.isEmpty) return null;
    final mots = normalise.split(' ');
    final absence =
        mots.any(_motsAbsent.contains) ||
        normalise.contains('pas la') ||
        normalise.contains('pas present') ||
        normalise.contains('pas presente');
    if (absence) return true;
    if (mots.any(_motsPresent.contains)) return false;
    return null;
  }

  /// Vrai si le mot ne sert pas à identifier un étudiant.
  static bool estMotIgnore(String mot) =>
      mot.length < 2 || _motsIgnores.contains(mot);
}
