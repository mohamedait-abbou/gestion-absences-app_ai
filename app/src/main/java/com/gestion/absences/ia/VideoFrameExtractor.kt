package com.gestion.absences.ia

import android.graphics.Bitmap
import android.graphics.Matrix
import android.media.MediaMetadataRetriever
import android.os.Build
import java.io.File

/**
 * Extraction d'images de la vidéo de classe (étape 2 de la phase 2).
 * On prend IMAGES_PAR_SECONDE images par seconde, réduites à LARGEUR_MAX_IMAGE.
 */
object VideoFrameExtractor {

    /** Appelle [traiter] pour chaque image extraite, une par une (pour ne pas saturer la mémoire). */
    suspend fun pourChaqueImage(
        video: File,
        imagesParSeconde: Int = ParametresIA.IMAGES_PAR_SECONDE,
        traiter: suspend (index: Int, total: Int, image: Bitmap) -> Unit
    ) {
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(video.absolutePath)
            val dureeMs = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0L
            val rotation = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toIntOrNull() ?: 0
            val largeurBrute = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)?.toIntOrNull() ?: 0
            val hauteurBrute = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)?.toIntOrNull() ?: 0

            val pasMs = 1000L / imagesParSeconde.coerceAtLeast(1)
            val total = (dureeMs / pasMs).toInt().coerceAtLeast(1)

            for (i in 0 until total) {
                val tempsUs = i * pasMs * 1000L
                val brute = extraire(retriever, tempsUs, largeurBrute, hauteurBrute) ?: continue
                val image = redresser(brute, rotation, largeurBrute, hauteurBrute)
                traiter(i, total, image)
            }
        } finally {
            retriever.release()
        }
    }

    private fun extraire(r: MediaMetadataRetriever, tempsUs: Long, largeur: Int, hauteur: Int): Bitmap? {
        val option = MediaMetadataRetriever.OPTION_CLOSEST
        val max = ParametresIA.LARGEUR_MAX_IMAGE
        val grand = maxOf(largeur, hauteur)
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1 && grand > max && largeur > 0 && hauteur > 0) {
            val echelle = max.toFloat() / grand
            r.getScaledFrameAtTime(tempsUs, option, (largeur * echelle).toInt(), (hauteur * echelle).toInt())
        } else {
            r.getFrameAtTime(tempsUs, option)?.let { reduire(it) }
        }
    }

    private fun reduire(b: Bitmap): Bitmap {
        val grand = maxOf(b.width, b.height)
        if (grand <= ParametresIA.LARGEUR_MAX_IMAGE) return b
        val e = ParametresIA.LARGEUR_MAX_IMAGE.toFloat() / grand
        return Bitmap.createScaledBitmap(b, (b.width * e).toInt(), (b.height * e).toInt(), true)
    }

    /**
     * Selon les téléphones, l'image renvoyée est déjà tournée ou non.
     * Si elle a encore l'orientation "brute" du capteur, on applique la rotation de la vidéo.
     */
    private fun redresser(b: Bitmap, rotation: Int, largeurBrute: Int, hauteurBrute: Int): Bitmap {
        if (rotation == 0 || largeurBrute == hauteurBrute) return b
        val orientationBrute = (largeurBrute > hauteurBrute) == (b.width > b.height)
        val doitTourner = if (rotation == 90 || rotation == 270) orientationBrute else false
        if (!doitTourner) return b
        val m = Matrix().apply { postRotate(rotation.toFloat()) }
        return Bitmap.createBitmap(b, 0, 0, b.width, b.height, m, true)
    }
}
