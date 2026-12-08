package com.gestion.absences.data.repository

import com.gestion.absences.data.asFlow
import com.gestion.absences.data.model.Role
import com.gestion.absences.data.model.User
import com.google.firebase.firestore.FirebaseFirestore
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.tasks.await

/** Comptes professeurs et étudiants (A-01, A-02). */
class UserRepository(
    private val db: FirebaseFirestore,
    private val authRepository: AuthRepository
) {
    private val users = db.collection("users")

    fun observerTous(): Flow<List<User>> = users.orderBy("nom").asFlow()

    fun observerEtudiantsDuGroupe(groupeId: String): Flow<List<User>> =
        users.whereEqualTo("role", Role.ETUDIANT.name)
            .whereEqualTo("groupeId", groupeId)
            .asFlow()

    suspend fun etudiantsDuGroupe(groupeId: String): List<User> =
        users.whereEqualTo("role", Role.ETUDIANT.name)
            .whereEqualTo("groupeId", groupeId)
            .get().await()
            .toObjects(User::class.java)
            .sortedBy { it.nom }

    suspend fun recuperer(id: String): User? =
        users.document(id).get().await().toObject(User::class.java)

    /** Création : compte Firebase Auth + profil Firestore avec le même identifiant. */
    suspend fun creer(user: User, motDePasse: String): String {
        val uid = authRepository.creerCompteAuth(user.email, motDePasse)
        users.document(uid).set(user.copy(id = uid)).await()
        return uid
    }

    /** Modification du profil (l'email de connexion, lui, reste celui de Firebase Auth). */
    suspend fun modifier(user: User) {
        users.document(user.id).update(
            mapOf(
                "nom" to user.nom,
                "prenom" to user.prenom,
                "role" to user.role.name,
                "groupeId" to user.groupeId
            )
        ).await()
    }

    /**
     * Suppression du profil. La Cloud Function `supprimerCompte` supprime ensuite
     * le compte Firebase Auth et les données de visage (impossible depuis le téléphone).
     */
    suspend fun supprimer(id: String) {
        users.document(id).delete().await()
    }
}
