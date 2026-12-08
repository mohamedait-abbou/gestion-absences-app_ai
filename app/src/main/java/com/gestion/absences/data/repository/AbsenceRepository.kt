package com.gestion.absences.data.repository

import com.gestion.absences.data.asFlow
import com.gestion.absences.data.model.Absence
import com.gestion.absences.data.model.ModeSaisie
import com.gestion.absences.data.model.Seance
import com.gestion.absences.data.model.StatutAbsence
import com.gestion.absences.data.model.User
import com.google.firebase.firestore.FirebaseFirestore
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.tasks.await
import kotlinx.coroutines.withTimeoutOrNull

/**
 * Absences : enregistrement de l'appel (P-02/P-04), historique (P-05),
 * consultation étudiant (E-01), statistiques (A-06).
 *
 * Chaque création d'absence déclenche côté serveur la Cloud Function
 * `notifierAbsence` (notification E-02 et alerte de seuil E-05).
 */
class AbsenceRepository(private val db: FirebaseFirestore) {

    private val absences = db.collection("absences")

    fun observerPourEtudiant(etudiantId: String): Flow<List<Absence>> =
        absences.whereEqualTo("etudiantId", etudiantId).asFlow()

    fun observerPourProf(profId: String): Flow<List<Absence>> =
        absences.whereEqualTo("profId", profId).asFlow()

    fun observerToutes(): Flow<List<Absence>> = absences.asFlow()

    suspend fun pourSeance(seanceId: String, profId: String): List<Absence> =
        absences.whereEqualTo("profId", profId)
            .whereEqualTo("seanceId", seanceId)
            .get().await()
            .toObjects(Absence::class.java)

    /**
     * Enregistre l'appel validé par le professeur, en une seule écriture groupée (batch) :
     *  - crée une absence pour chaque étudiant absent qui n'en avait pas encore ;
     *  - supprime l'absence d'un étudiant finalement présent (correction d'un appel déjà fait) ;
     *  - marque la séance comme "appel fait".
     *
     * Hors ligne, Firestore garde le batch en attente et l'envoie au retour de la connexion.
     * @return true si synchronisé avec le serveur, false si enregistré localement en attente d'envoi.
     */
    suspend fun enregistrerAppel(
        seance: Seance,
        etudiants: List<User>,
        absentsIds: Set<String>,
        mode: ModeSaisie
    ): Boolean {
        val existantes = runCatching { pourSeance(seance.id, seance.profId) }
            .getOrDefault(emptyList())
            .associateBy { it.etudiantId }

        val batch = db.batch()
        for (etudiant in etudiants) {
            val ref = absences.document(Absence.idPour(seance.id, etudiant.id))
            val existante = existantes[etudiant.id]
            if (etudiant.id in absentsIds) {
                if (existante == null) {
                    batch.set(
                        ref,
                        Absence(
                            seanceId = seance.id,
                            etudiantId = etudiant.id,
                            statut = StatutAbsence.ABSENT,
                            mode = mode,
                            profId = seance.profId,
                            groupeId = seance.groupeId,
                            matiereId = seance.matiereId,
                            matiereNom = seance.matiereNom,
                            date = seance.date,
                            heureDebut = seance.heureDebut,
                            etudiantNom = etudiant.nomComplet
                        )
                    )
                }
            } else if (existante != null) {
                batch.delete(ref)
            }
        }
        batch.update(db.collection("seances").document(seance.id), "appelFait", true)
        val envoi = batch.commit()
        // Hors ligne, commit() ne se termine qu'au retour du réseau : on n'attend pas indéfiniment.
        return withTimeoutOrNull(8_000) { envoi.await(); true } ?: false
    }
}
