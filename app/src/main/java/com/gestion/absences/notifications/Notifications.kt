package com.gestion.absences.notifications

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.gestion.absences.MainActivity
import com.gestion.absences.R
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

object NotificationHelper {
    const val CANAL = "absences"

    fun creerCanal(context: Context) {
        val canal = NotificationChannel(
            CANAL,
            context.getString(R.string.channel_absences),
            NotificationManager.IMPORTANCE_HIGH
        ).apply { description = context.getString(R.string.channel_absences_desc) }
        context.getSystemService(NotificationManager::class.java).createNotificationChannel(canal)
    }

    fun afficher(context: Context, titre: String, texte: String) {
        if (ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED && android.os.Build.VERSION.SDK_INT >= 33
        ) return

        val intent = Intent(context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        val pending = PendingIntent.getActivity(context, 0, intent, PendingIntent.FLAG_IMMUTABLE)
        val notification = NotificationCompat.Builder(context, CANAL)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(titre)
            .setContentText(texte)
            .setStyle(NotificationCompat.BigTextStyle().bigText(texte))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(pending)
            .build()
        NotificationManagerCompat.from(context).notify(System.currentTimeMillis().toInt(), notification)
    }
}

/**
 * Réception des notifications push envoyées par les Cloud Functions :
 *  - "Vous avez été marqué absent" (E-02)
 *  - "Seuil d'absences atteint" (E-05)
 *  - "Votre réclamation a reçu une réponse" (E-04)
 *
 * Application en arrière-plan : Android affiche lui-même la notification.
 * Application ouverte : onMessageReceived est appelé, on l'affiche nous-mêmes.
 */
class AbsencesMessagingService : FirebaseMessagingService() {

    override fun onMessageReceived(message: RemoteMessage) {
        val titre = message.notification?.title ?: message.data["titre"] ?: "Gestion des absences"
        val texte = message.notification?.body ?: message.data["texte"] ?: return
        NotificationHelper.afficher(applicationContext, titre, texte)
    }

    /** Le jeton de l'appareil a changé : on met à jour le profil si un utilisateur est connecté. */
    override fun onNewToken(token: String) {
        val uid = FirebaseAuth.getInstance().currentUser?.uid ?: return
        FirebaseFirestore.getInstance().collection("users").document(uid).update("jetonFCM", token)
    }
}
