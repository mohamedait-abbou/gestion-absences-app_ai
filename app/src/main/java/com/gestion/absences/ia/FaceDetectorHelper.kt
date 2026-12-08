package com.gestion.absences.ia

import android.graphics.Bitmap
import android.graphics.Rect
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.face.Face
import com.google.mlkit.vision.face.FaceDetection
import com.google.mlkit.vision.face.FaceDetectorOptions
import kotlinx.coroutines.tasks.await
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Détection de visage avec ML Kit (étape 2 des phases 1 et 2).
 * Tout s'exécute sur le téléphone, sans connexion.
 */
class FaceDetectorHelper {

    /** Mode précis : pour l'enregistrement (une photo, on a le temps). */
    private val detecteurPrecis = FaceDetection.getClient(
        FaceDetectorOptions.Builder()
            .setPerformanceMode(FaceDetectorOptions.PERFORMANCE_MODE_ACCURATE)
            .setMinFaceSize(0.15f)
            .build()
    )

    /** Mode rapide : pour les ~30 images de la vidéo de classe. */
    private val detecteurRapide = FaceDetection.getClient(
        FaceDetectorOptions.Builder()
            .setPerformanceMode(FaceDetectorOptions.PERFORMANCE_MODE_FAST)
            .setMinFaceSize(ParametresIA.TAILLE_MIN_VISAGE)
            .build()
    )

    suspend fun detecter(bitmap: Bitmap, rapide: Boolean): List<Face> {
        val detecteur = if (rapide) detecteurRapide else detecteurPrecis
        return detecteur.process(InputImage.fromBitmap(bitmap, 0)).await()
    }

    fun fermer() {
        detecteurPrecis.close()
        detecteurRapide.close()
    }

    companion object {
        /**
         * Recadre le visage (avec une petite marge) en carré, puis le redimensionne
         * à la taille d'entrée du modèle (112×112 pour MobileFaceNet).
         */
        fun recadrer(source: Bitmap, boite: Rect, taille: Int, marge: Float = 0.15f): Bitmap {
            val cote = max(boite.width(), boite.height()) * (1f + 2 * marge)
            val cx = boite.exactCenterX()
            val cy = boite.exactCenterY()
            val gauche = max(0, (cx - cote / 2).roundToInt())
            val haut = max(0, (cy - cote / 2).roundToInt())
            val droite = min(source.width, (cx + cote / 2).roundToInt())
            val bas = min(source.height, (cy + cote / 2).roundToInt())
            val l = max(1, droite - gauche)
            val h = max(1, bas - haut)
            val recadre = Bitmap.createBitmap(source, gauche, haut, l, h)
            return Bitmap.createScaledBitmap(recadre, taille, taille, true)
        }
    }
}
