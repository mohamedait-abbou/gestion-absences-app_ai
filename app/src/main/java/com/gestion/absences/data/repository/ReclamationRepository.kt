package com.gestion.absences.data.repository

import android.net.Uri
import com.gestion.absences.data.asFlow
import com.gestion.absences.data.model.Absence
import com.gestion.absences.data.model.Reclamation
import com.gestion.absences.data.model.StatutAbsence
import com.gestion.absences.data.model.StatutReclamation
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.storage.FirebaseStorage
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.tasks.await
import java.util.UUID

/** Réclamations : envoi (E-03), suivi (E-04), réponse du professeur (P-06). */
class ReclamationRepository(
    private val db: FirebaseFirestore,
    private val storage: FirebaseStorage
) {
    private val reclamations = db.collection("reclamations")

    fun observerPourEtudiant(etudiantId: String): Flow<List<Reclamation>> =
        reclamations.whereEqualTo("etudiantId", etudiantId).asFlow()

    fun observerPourProf(profId: String): Flow<List<Reclamation>> =
        reclamations.whereEqualTo("profId", profId).asFlow()

    /** Envoie la photo du justificatif dans Firebase Storage puis crée la réclamation. */
    suspend fun envoyer(absence: Absence, message: String, photo: Uri?, etudiantNom: String) {
        val url = photo?.let {
            val ref = storage.reference.child("justificatifs/${absence.etudiantId}/${UUID.randomUUID()}.jpg")
            ref.putFile(it).await()
            ref.downloadUrl.await().toString()
        }
        val reclamation = Reclamation(
            absenceId = absence.id,
            etudiantId = absence.etudiantId,
            message = message.trim(),
            justificatifUrl = url,
            statut = StatutReclamation.EN_ATTENTE,
            date = System.currentTimeMillis(),
            profId = absence.profId,
            etudiantNom = etudiantNom,
            matiereNom = absence.matiereNom,
            dateAbsence = absence.date
        )
        reclamations.add(reclamation).await()
    }

    /** Le professeur accepte ou refuse ; si acceptée, l'absence passe en JUSTIFIE. */
    suspend fun repondre(reclamation: Reclamation, acceptee: Boolean, commentaire: String) {
        val batch = db.batch()
        batch.update(
            reclamations.document(reclamation.id),
            mapOf(
                "statut" to (if (acceptee) StatutReclamation.ACCEPTEE else StatutReclamation.REFUSEE).name,
                "reponseProf" to commentaire.trim()
            )
        )
        batch.update(
            db.collection("absences").document(reclamation.absenceId),
            "statut",
            (if (acceptee) StatutAbsence.JUSTIFIE else StatutAbsence.ABSENT).name
        )
        batch.commit().await()
    }
}
