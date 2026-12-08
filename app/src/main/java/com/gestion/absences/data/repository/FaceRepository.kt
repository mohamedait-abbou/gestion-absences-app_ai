package com.gestion.absences.data.repository

import com.google.firebase.firestore.FieldValue
import com.google.firebase.firestore.FirebaseFirestore
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.tasks.await

/**
 * Stockage des embeddings du visage (A-05).
 *
 * Les vecteurs sont dans la sous-collection `users/{id}/prive/visage` plutôt que
 * dans le document `users` lui-même : les règles Firestore peuvent ainsi les
 * réserver à l'administrateur et aux professeurs, alors qu'un étudiant peut lire
 * son propre profil. Les photos ne sont jamais stockées, seulement les vecteurs.
 *
 * Firestore n'accepte pas les tableaux de tableaux : chaque vecteur est rangé dans
 * un petit objet { v: [...] }.
 */
class FaceRepository(private val db: FirebaseFirestore) {

    private fun docVisage(userId: String) =
        db.collection("users").document(userId).collection("prive").document("visage")

    suspend fun enregistrerEmbeddings(userId: String, embeddings: List<FloatArray>) {
        val data = mapOf(
            "embeddings" to embeddings.map { vecteur -> mapOf("v" to vecteur.map { it.toDouble() }) },
            "dimension" to (embeddings.firstOrNull()?.size ?: 0),
            "date" to FieldValue.serverTimestamp(),
            "consentement" to true
        )
        val batch = db.batch()
        batch.set(docVisage(userId), data)
        batch.update(db.collection("users").document(userId), "visageEnregistre", true)
        batch.commit().await()
    }

    suspend fun supprimerEmbeddings(userId: String) {
        val batch = db.batch()
        batch.delete(docVisage(userId))
        batch.update(db.collection("users").document(userId), "visageEnregistre", false)
        batch.commit().await()
    }

    /** Charge les embeddings des étudiants d'un groupe : étudiantId -> liste de vecteurs. */
    suspend fun chargerPourEtudiants(etudiantIds: List<String>): Map<String, List<FloatArray>> =
        coroutineScope {
            etudiantIds.map { id ->
                async {
                    val snap = runCatching { docVisage(id).get().await() }.getOrNull()
                    @Suppress("UNCHECKED_CAST")
                    val brut = snap?.get("embeddings") as? List<Map<String, Any>> ?: emptyList()
                    val vecteurs = brut.mapNotNull { m ->
                        (m["v"] as? List<*>)?.map { (it as Number).toFloat() }?.toFloatArray()
                    }
                    id to vecteurs
                }
            }.awaitAll().filter { it.second.isNotEmpty() }.toMap()
        }
}
