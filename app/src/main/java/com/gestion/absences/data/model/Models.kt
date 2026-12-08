package com.gestion.absences.data.model

import com.google.firebase.firestore.DocumentId
import com.google.firebase.firestore.Exclude

/*
 * Modèle de données Firestore (section 8 du cahier des charges).
 *
 * Les 6 collections du cahier des charges sont respectées. Quelques champs
 * "dénormalisés" sont ajoutés (ex. matiereNom dans une absence) : Firestore
 * ne fait pas de jointures, ces copies évitent de multiplier les lectures et
 * permettent d'écrire des règles de sécurité simples (ex. profId dans absences).
 *
 * Les classes utilisent des `var` avec valeurs par défaut : c'est ce
 * qu'exige Firestore pour reconstruire les objets (toObject).
 */

enum class Role { ADMIN, PROF, ETUDIANT }

enum class StatutAbsence { ABSENT, JUSTIFIE }

enum class ModeSaisie { MANUEL, IA }

enum class StatutReclamation { EN_ATTENTE, ACCEPTEE, REFUSEE }

/** Collection `users`. Les embeddings du visage sont dans une sous-collection protégée (voir FaceRepository). */
data class User(
    @DocumentId var id: String = "",
    var nom: String = "",
    var prenom: String = "",
    var email: String = "",
    var role: Role = Role.ETUDIANT,
    var groupeId: String? = null,
    var jetonFCM: String? = null,
    var visageEnregistre: Boolean = false
) {
    @get:Exclude
    val nomComplet: String get() = "$prenom $nom".trim()
}

/** Collection `groupes`. */
data class Groupe(
    @DocumentId var id: String = "",
    var nom: String = "",
    var filiere: String = "",
    var niveau: String = ""
)

/** Collection `matieres`. */
data class Matiere(
    @DocumentId var id: String = "",
    var nom: String = "",
    var profId: String? = null,
    var groupeIds: List<String> = emptyList()
)

/** Collection `seances`. date au format yyyy-MM-dd, heures au format HH:mm (triables comme du texte). */
data class Seance(
    @DocumentId var id: String = "",
    var matiereId: String = "",
    var groupeId: String = "",
    var profId: String = "",
    var date: String = "",
    var heureDebut: String = "",
    var heureFin: String = "",
    var appelFait: Boolean = false,
    // dénormalisé pour l'affichage
    var matiereNom: String = "",
    var groupeNom: String = ""
)

/**
 * Collection `absences` : une ligne par absence enregistrée.
 * L'identifiant du document vaut "<seanceId>_<etudiantId>" pour éviter les doublons
 * si le professeur refait l'appel.
 */
data class Absence(
    @DocumentId var id: String = "",
    var seanceId: String = "",
    var etudiantId: String = "",
    var statut: StatutAbsence = StatutAbsence.ABSENT,
    var mode: ModeSaisie = ModeSaisie.MANUEL,
    // dénormalisé
    var profId: String = "",
    var groupeId: String = "",
    var matiereId: String = "",
    var matiereNom: String = "",
    var date: String = "",
    var heureDebut: String = "",
    var etudiantNom: String = ""
) {
    companion object {
        fun idPour(seanceId: String, etudiantId: String) = "${seanceId}_$etudiantId"
    }
}

/** Collection `reclamations`. */
data class Reclamation(
    @DocumentId var id: String = "",
    var absenceId: String = "",
    var etudiantId: String = "",
    var message: String = "",
    var justificatifUrl: String? = null,
    var statut: StatutReclamation = StatutReclamation.EN_ATTENTE,
    var reponseProf: String? = null,
    var date: Long = 0L,
    // dénormalisé
    var profId: String = "",
    var etudiantNom: String = "",
    var matiereNom: String = "",
    var dateAbsence: String = ""
)
