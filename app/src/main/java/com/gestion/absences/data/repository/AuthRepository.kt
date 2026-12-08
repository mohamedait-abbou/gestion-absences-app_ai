package com.gestion.absences.data.repository

import android.content.Context
import com.gestion.absences.data.model.User
import com.google.firebase.FirebaseApp
import com.google.firebase.auth.EmailAuthProvider
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.messaging.FirebaseMessaging
import kotlinx.coroutines.tasks.await

/**
 * Connexion (C-01), profil et rôle (C-02), mot de passe et déconnexion (C-03).
 * Les mots de passe sont gérés uniquement par Firebase Auth : ils ne sont jamais
 * stockés dans Firestore ni dans l'application.
 */
class AuthRepository(
    private val context: Context,
    private val auth: FirebaseAuth,
    private val db: FirebaseFirestore
) {
    val currentUserId: String? get() = auth.currentUser?.uid

    suspend fun login(email: String, motDePasse: String): User {
        auth.signInWithEmailAndPassword(email.trim(), motDePasse).await()
        val user = currentUserProfile()
            ?: run {
                auth.signOut()
                throw IllegalStateException("Ce compte n'a pas de profil. Contactez l'administrateur.")
            }
        enregistrerJetonFcm()
        return user
    }

    suspend fun currentUserProfile(): User? {
        val uid = currentUserId ?: return null
        return db.collection("users").document(uid).get().await().toObject(User::class.java)
    }

    /** Enregistre le jeton de l'appareil pour que la Cloud Function puisse notifier l'utilisateur. */
    suspend fun enregistrerJetonFcm() {
        val uid = currentUserId ?: return
        runCatching {
            val jeton = FirebaseMessaging.getInstance().token.await()
            db.collection("users").document(uid).update("jetonFCM", jeton).await()
        }
    }

    suspend fun logout() {
        val uid = currentUserId
        // On retire le jeton pour ne plus recevoir les notifications de ce compte sur cet appareil.
        if (uid != null) runCatching {
            db.collection("users").document(uid).update("jetonFCM", null).await()
        }
        auth.signOut()
    }

    suspend fun changerMotDePasse(ancien: String, nouveau: String) {
        val user = auth.currentUser ?: throw IllegalStateException("Non connecté")
        val email = user.email ?: throw IllegalStateException("Compte sans email")
        user.reauthenticate(EmailAuthProvider.getCredential(email, ancien)).await()
        user.updatePassword(nouveau).await()
    }

    /**
     * Crée un compte Firebase Auth SANS déconnecter l'administrateur.
     * Astuce : on passe par une seconde instance FirebaseApp, qui a sa propre session.
     */
    suspend fun creerCompteAuth(email: String, motDePasse: String): String {
        val secondaire = FirebaseApp.getApps(context).firstOrNull { it.name == APP_SECONDAIRE }
            ?: FirebaseApp.initializeApp(context, FirebaseApp.getInstance().options, APP_SECONDAIRE)
        val authSecondaire = FirebaseAuth.getInstance(secondaire)
        val resultat = authSecondaire.createUserWithEmailAndPassword(email.trim(), motDePasse).await()
        val uid = resultat.user?.uid ?: throw IllegalStateException("Création du compte impossible")
        authSecondaire.signOut()
        return uid
    }

    suspend fun envoyerEmailReinitialisation(email: String) {
        auth.sendPasswordResetEmail(email.trim()).await()
    }

    private companion object {
        const val APP_SECONDAIRE = "creation-comptes"
    }
}
