import 'dart:typed_data';
import 'models.dart';

/*
 * CONTRAT D'ÉCHANGE entre le module IA et l'écran d'appel.
 * Le module IA produit un ResultatAppel ; l'écran l'affiche, le prof corrige, puis valide.
 * L'appel manuel produit le même objet (visagesInconnus vide) => un seul écran.
 * Rien ici n'est envoyé tel quel à Firebase : seules les absences validées le sont.
 */

class ResultatAppel {
  final String seanceId;
  final ModeSaisie mode;
  final List<EtudiantReconnu> presents;
  final List<String> absents; // ids
  final List<VisageInconnu> visagesInconnus;
  final int imagesAnalysees;

  const ResultatAppel({
    required this.seanceId,
    required this.mode,
    required this.presents,
    required this.absents,
    this.visagesInconnus = const [],
    this.imagesAnalysees = 0,
  });
}

class EtudiantReconnu {
  final String etudiantId;
  final int nbImages;
  final double scoreMax;
  const EtudiantReconnu({required this.etudiantId, required this.nbImages, required this.scoreMax});
}

/** Recadrage gardé en mémoire uniquement (confidentialité : jamais stocké ni envoyé). */
class VisageInconnu {
  final String id;
  final Uint8List recadragePng; // image PNG en mémoire
  final int nbImages;
  final String? suggestionEtudiantId;

  const VisageInconnu({
    required this.id,
    required this.recadragePng,
    required this.nbImages,
    this.suggestionEtudiantId,
  });
}
