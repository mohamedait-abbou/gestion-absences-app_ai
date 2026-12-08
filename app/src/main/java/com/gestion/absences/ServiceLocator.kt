package com.gestion.absences

import android.content.Context
import com.gestion.absences.data.model.ResultatAppel
import com.gestion.absences.data.model.User
import com.gestion.absences.data.repository.AbsenceRepository
import com.gestion.absences.data.repository.AuthRepository
import com.gestion.absences.data.repository.FaceRepository
import com.gestion.absences.data.repository.ReclamationRepository
import com.gestion.absences.data.repository.ReferentielRepository
import com.gestion.absences.data.repository.SeanceRepository
import com.gestion.absences.data.repository.UserRepository
import com.gestion.absences.ia.FaceRecognitionEngine
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.storage.FirebaseStorage
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow

/**
 * Injection de dépendances minimale (sans bibliothèque) : un seul endroit
 * qui crée les Repositories et les partage entre les ViewModels.
 */
object ServiceLocator {

    private lateinit var appContext: Context

    fun init(context: Context) {
        appContext = context.applicationContext
    }

    private val auth by lazy { FirebaseAuth.getInstance() }
    private val db by lazy { FirebaseFirestore.getInstance() }
    private val storage by lazy { FirebaseStorage.getInstance() }

    val authRepository by lazy { AuthRepository(appContext, auth, db) }
    val userRepository by lazy { UserRepository(db, authRepository) }
    val referentielRepository by lazy { ReferentielRepository(db) }
    val seanceRepository by lazy { SeanceRepository(db) }
    val absenceRepository by lazy { AbsenceRepository(db) }
    val reclamationRepository by lazy { ReclamationRepository(db, storage) }
    val faceRepository by lazy { FaceRepository(db) }

    /** Moteur IA, chargé à la première utilisation (le modèle TFLite pèse quelques Mo). */
    val faceEngine by lazy { FaceRecognitionEngine(appContext) }

    /** Utilisateur connecté (profil Firestore). */
    private val _session = MutableStateFlow<User?>(null)
    val session: StateFlow<User?> = _session
    fun ouvrirSession(user: User?) { _session.value = user }

    /**
     * Résultat de l'appel IA en attente de validation.
     * Il contient des images (Bitmap) qu'on ne peut pas passer en argument de navigation :
     * on le garde ici, en mémoire seulement, entre l'écran vidéo et l'écran de résultat,
     * qui l'observe et le consomme (remet à null).
     */
    val resultatAppelEnAttente = MutableStateFlow<ResultatAppel?>(null)
}
