package com.gestion.absences.ia

import android.content.Context
import android.graphics.Bitmap
import org.tensorflow.lite.Interpreter
import java.io.FileInputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.MappedByteBuffer
import java.nio.channels.FileChannel
import kotlin.math.sqrt

/**
 * Transforme un visage recadré en vecteur de nombres (embedding) avec
 * MobileFaceNet au format TensorFlow Lite (étape 3 des phases 1 et 2).
 *
 * La taille d'entrée (souvent 112×112) et la dimension de sortie (souvent 128 ou 192)
 * sont lues directement dans le modèle : on peut donc changer de variante de
 * MobileFaceNet sans modifier le code.
 */
class FaceEmbedder(context: Context) {

    private val interpreteur: Interpreter
    /** Taille de lot attendue par le modèle (certaines variantes de MobileFaceNet attendent 2 images). */
    private val lot: Int
    val tailleEntree: Int
    val dimension: Int

    init {
        val modele = try {
            chargerModele(context, ParametresIA.FICHIER_MODELE)
        } catch (e: Exception) {
            throw IllegalStateException(
                "Modèle ${ParametresIA.FICHIER_MODELE} introuvable dans app/src/main/assets/ (voir README).", e
            )
        }
        interpreteur = Interpreter(modele, Interpreter.Options().setNumThreads(4))
        val entree = interpreteur.getInputTensor(0).shape()   // [1, 112, 112, 3] (ou [2, ...] selon la variante)
        lot = entree[0].coerceAtLeast(1)
        tailleEntree = entree[1]
        val sortie = interpreteur.getOutputTensor(0).shape()  // [1, D]
        dimension = sortie.last()
    }

    /** Embedding normalisé (norme 1) : la similarité cosinus devient un simple produit scalaire. */
    @Synchronized
    fun embedding(visage: Bitmap): FloatArray {
        val image = if (visage.width != tailleEntree || visage.height != tailleEntree)
            Bitmap.createScaledBitmap(visage, tailleEntree, tailleEntree, true) else visage

        val tampon = ByteBuffer.allocateDirect(4 * lot * tailleEntree * tailleEntree * 3).order(ByteOrder.nativeOrder())
        val pixels = IntArray(tailleEntree * tailleEntree)
        image.getPixels(pixels, 0, tailleEntree, 0, 0, tailleEntree, tailleEntree)
        repeat(lot) { // si le modèle attend un lot de 2, on y met deux fois la même image
            for (p in pixels) {
                // Normalisation attendue par MobileFaceNet : (valeur - 127.5) / 128
                tampon.putFloat(((p shr 16 and 0xFF) - 127.5f) / 128f)
                tampon.putFloat(((p shr 8 and 0xFF) - 127.5f) / 128f)
                tampon.putFloat(((p and 0xFF) - 127.5f) / 128f)
            }
        }
        tampon.rewind()

        val sortie = Array(lot) { FloatArray(dimension) }
        interpreteur.run(tampon, sortie)
        return normaliser(sortie[0])
    }

    fun fermer() = interpreteur.close()

    companion object {
        fun normaliser(v: FloatArray): FloatArray {
            var somme = 0f
            for (x in v) somme += x * x
            val norme = sqrt(somme).takeIf { it > 0f } ?: 1f
            return FloatArray(v.size) { v[it] / norme }
        }

        private fun chargerModele(context: Context, nom: String): MappedByteBuffer {
            context.assets.openFd(nom).use { fd ->
                FileInputStream(fd.fileDescriptor).use { flux ->
                    return flux.channel.map(FileChannel.MapMode.READ_ONLY, fd.startOffset, fd.declaredLength)
                }
            }
        }
    }
}
