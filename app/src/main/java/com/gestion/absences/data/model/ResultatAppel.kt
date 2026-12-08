package com.gestion.absences.data.model

import android.graphics.Bitmap

/*
 * CONTRAT D'ÉCHANGE entre le module IA (Perso 4) et l'écran d'appel (Perso 2).
 *
 * Le module IA produit un ResultatAppel ; l'écran "Résultat de l'appel" l'affiche,
 * le professeur corrige, puis valide. L'appel manuel produit le même objet
 * (avec visagesInconnus vide), ce qui permet un seul écran pour les deux modes.
 *
 * Rien de ce qui est ici n'est envoyé tel quel à Firebase : seules les absences
 * validées le sont (AbsenceRepository.enregistrerAppel).
 */
data class ResultatAppel(
    val seanceId: String,
    val mode: ModeSaisie,
    val presents: List<EtudiantReconnu>,
    val absents: List<String>,                 // ids des étudiants non reconnus
    val visagesInconnus: List<VisageInconnu>,  // visages vus mais non associés à un étudiant
    val imagesAnalysees: Int = 0
)

data class EtudiantReconnu(
    val etudiantId: String,
    val nbImages: Int,      // nombre d'images de la vidéo où l'étudiant a été reconnu
    val scoreMax: Float     // meilleure similarité cosinus (0..1)
)

/** Recadrage gardé en mémoire uniquement (confidentialité : jamais stocké ni envoyé). */
data class VisageInconnu(
    val id: String,
    val recadrage: Bitmap,
    val nbImages: Int,
    val suggestionEtudiantId: String? = null  // étudiant le plus proche, sous le seuil
)
