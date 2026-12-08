package com.gestion.absences

import android.app.Application
import com.gestion.absences.notifications.NotificationHelper
import com.google.firebase.FirebaseApp
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.firestore.FirebaseFirestoreSettings
import com.google.firebase.firestore.PersistentCacheSettings

class AbsencesApp : Application() {
    override fun onCreate() {
        super.onCreate()
        FirebaseApp.initializeApp(this)

        // Cache local persistant : l'application reste consultable hors ligne et
        // un appel fait sans réseau est envoyé automatiquement au retour de la connexion.
        FirebaseFirestore.getInstance().firestoreSettings = FirebaseFirestoreSettings.Builder()
            .setLocalCacheSettings(PersistentCacheSettings.newBuilder().build())
            .build()

        ServiceLocator.init(this)
        NotificationHelper.creerCanal(this)
    }
}
