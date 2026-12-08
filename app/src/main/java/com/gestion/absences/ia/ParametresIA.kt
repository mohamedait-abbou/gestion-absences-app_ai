package com.gestion.absences.ia

/**
 * Paramètres du module de reconnaissance faciale (section 6 du cahier des charges).
 * Ce sont les valeurs à RÉGLER PENDANT LES TESTS en classe : voir README, section "Régler l'IA".
 */
object ParametresIA {

    /** Nom du modèle dans app/src/main/assets/. */
    const val FICHIER_MODELE = "mobilefacenet.tflite"

    /** Durée de la vidéo de classe. */
    const val DUREE_VIDEO_SECONDES = 10

    /** Images extraites par seconde de vidéo (compromis précision / temps de calcul). */
    const val IMAGES_PAR_SECONDE = 3

    /**
     * Seuil de similarité cosinus (0..1) pour considérer qu'un visage est celui d'un étudiant.
     * Plus haut = moins de faux positifs, mais plus de visages non reconnus.
     * Point de départ pour MobileFaceNet : 0.60 ; à ajuster entre 0.50 et 0.75.
     */
    const val SEUIL_SIMILARITE = 0.60f

    /** Un étudiant est présent s'il est reconnu dans au moins ce nombre d'images. */
    const val IMAGES_MIN_PRESENCE = 2

    /** Deux visages inconnus plus similaires que ce seuil sont considérés comme la même personne. */
    const val SEUIL_REGROUPEMENT_INCONNUS = 0.55f

    /** Un visage inconnu n'est signalé au professeur que s'il apparaît dans au moins N images. */
    const val IMAGES_MIN_INCONNU = 2

    /** Taille minimale d'un visage, en proportion de la largeur de l'image (ignore les visages trop petits). */
    const val TAILLE_MIN_VISAGE = 0.04f

    /** Les images de la vidéo sont réduites à cette largeur max avant analyse (vitesse). */
    const val LARGEUR_MAX_IMAGE = 1280

    /** Nombre de photos à l'enregistrement d'un étudiant (A-05). */
    const val PHOTOS_MIN = 3
    const val PHOTOS_MAX = 5
}
