package com.gestion.absences.ia

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Matrix
import com.gestion.absences.data.model.EtudiantReconnu
import com.gestion.absences.data.model.ModeSaisie
import com.gestion.absences.data.model.ResultatAppel
import com.gestion.absences.data.model.VisageInconnu
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File
import java.util.UUID

/**
 * Moteur de reconnaissance faciale : enchaîne détection (ML Kit), embedding
 * (MobileFaceNet / TFLite) et comparaison (cosinus). Entièrement hors ligne.
 *
 * Phase 1 (A-05) : [embeddingsEnregistrement]
 * Phase 2 (P-03) : [analyserVideo]
 */
class FaceRecognitionEngine(private val context: Context) {

    private val detecteur by lazy { FaceDetectorHelper() }
    private val embedder by lazy { FaceEmbedder(context) }

    /** Résultat de l'analyse d'une photo d'enregistrement. */
    sealed class ResultatPhoto {
        data class Ok(val recadrage: Bitmap, val embeddings: List<FloatArray>) : ResultatPhoto()
        data class Erreur(val message: String) : ResultatPhoto()
    }

    /** Vérifie que le modèle est bien présent et lisible (affiche une erreur claire sinon). */
    suspend fun verifierModele(): String? = withContext(Dispatchers.Default) {
        runCatching { embedder.dimension }.exceptionOrNull()?.message
    }

    // ------------------------------------------------------------------ Phase 1 : enregistrement

    /**
     * Une photo d'enregistrement -> 2 vecteurs : le visage et son miroir horizontal.
     * Le miroir rend la reconnaissance plus robuste aux visages légèrement de profil.
     */
    suspend fun embeddingsEnregistrement(photo: Bitmap): ResultatPhoto = withContext(Dispatchers.Default) {
        val visages = detecteur.detecter(photo, rapide = false)
        when {
            visages.isEmpty() -> ResultatPhoto.Erreur("Aucun visage détecté. Rapprochez-vous et améliorez l'éclairage.")
            visages.size > 1 -> ResultatPhoto.Erreur("Plusieurs visages détectés : un seul étudiant doit être dans le cadre.")
            else -> {
                val recadrage = FaceDetectorHelper.recadrer(photo, visages[0].boundingBox, embedder.tailleEntree)
                val miroir = Bitmap.createBitmap(
                    recadrage, 0, 0, recadrage.width, recadrage.height,
                    Matrix().apply { preScale(-1f, 1f) }, true
                )
                ResultatPhoto.Ok(recadrage, listOf(embedder.embedding(recadrage), embedder.embedding(miroir)))
            }
        }
    }

    // ------------------------------------------------------------------ Phase 2 : reconnaissance

    /** Visage inconnu en cours de regroupement (même personne vue dans plusieurs images). */
    private class GroupeInconnu(
        var representant: FloatArray,
        var recadrage: Bitmap,
        var taille: Int,
        val images: MutableSet<Int> = mutableSetOf(),
        val suggestions: MutableMap<String, Int> = mutableMapOf()
    )

    /**
     * Analyse la vidéo de classe et produit le ResultatAppel (contrat avec l'écran d'appel).
     *
     * @param galerie   étudiantId -> vecteurs enregistrés (uniquement les étudiants du groupe de la séance)
     * @param etudiantIds tous les étudiants du groupe (ceux sans visage enregistré finissent "absents")
     * @param progression appelée avec une valeur entre 0 et 1
     */
    suspend fun analyserVideo(
        video: File,
        seanceId: String,
        etudiantIds: List<String>,
        galerie: Map<String, List<FloatArray>>,
        progression: (Float) -> Unit = {}
    ): ResultatAppel = withContext(Dispatchers.Default) {

        val imagesParEtudiant = HashMap<String, MutableSet<Int>>()
        val scoreMax = HashMap<String, Float>()
        val inconnus = ArrayList<GroupeInconnu>()
        var nbImages = 0

        VideoFrameExtractor.pourChaqueImage(video) { index, total, image ->
            nbImages++
            val visages = detecteur.detecter(image, rapide = true)
                .filter { it.boundingBox.width() >= image.width * ParametresIA.TAILLE_MIN_VISAGE }

            val recadrages = visages.map { FaceDetectorHelper.recadrer(image, it.boundingBox, embedder.tailleEntree) }
            val vecteurs = recadrages.map { embedder.embedding(it) }

            val (retenus, meilleurs) = FaceMatcher.associer(vecteurs, galerie, ParametresIA.SEUIL_SIMILARITE)

            vecteurs.forEachIndexed { i, v ->
                val c = retenus[i]
                if (c != null) {
                    imagesParEtudiant.getOrPut(c.etudiantId) { mutableSetOf() } += index
                    scoreMax[c.etudiantId] = maxOf(scoreMax[c.etudiantId] ?: 0f, c.score)
                } else {
                    regrouperInconnu(inconnus, v, recadrages[i], visages[i].boundingBox.width(), index, meilleurs[i]?.etudiantId)
                }
            }
            progression((index + 1f) / total)
        }

        // Étape 4 : présent si reconnu dans plusieurs images.
        val presents = imagesParEtudiant
            .filter { it.value.size >= ParametresIA.IMAGES_MIN_PRESENCE }
            .map { (id, images) -> EtudiantReconnu(id, images.size, scoreMax[id] ?: 0f) }
            .sortedByDescending { it.nbImages }
        val idsPresents = presents.map { it.etudiantId }.toSet()

        val visagesInconnus = inconnus
            .filter { it.images.size >= ParametresIA.IMAGES_MIN_INCONNU }
            .sortedByDescending { it.images.size }
            .map { g ->
                VisageInconnu(
                    id = UUID.randomUUID().toString(),
                    recadrage = g.recadrage,
                    nbImages = g.images.size,
                    suggestionEtudiantId = g.suggestions.maxByOrNull { it.value }?.key?.takeIf { it !in idsPresents }
                )
            }

        ResultatAppel(
            seanceId = seanceId,
            mode = ModeSaisie.IA,
            presents = presents,
            absents = etudiantIds.filter { it !in idsPresents },
            visagesInconnus = visagesInconnus,
            imagesAnalysees = nbImages
        )
    }

    /** Range un visage non reconnu avec les autres vues de la même personne (même inconnu). */
    private fun regrouperInconnu(
        groupes: MutableList<GroupeInconnu>,
        v: FloatArray,
        recadrage: Bitmap,
        taille: Int,
        image: Int,
        suggestion: String?
    ) {
        val proche = groupes.maxByOrNull { FaceMatcher.similarite(it.representant, v) }
        val g = if (proche != null && FaceMatcher.similarite(proche.representant, v) >= ParametresIA.SEUIL_REGROUPEMENT_INCONNUS) {
            proche
        } else {
            GroupeInconnu(v, recadrage, taille).also { groupes += it }
        }
        g.images += image
        suggestion?.let { g.suggestions[it] = (g.suggestions[it] ?: 0) + 1 }
        // On garde la plus grande vue du visage pour l'afficher au professeur.
        if (taille > g.taille) {
            g.recadrage = recadrage
            g.taille = taille
            g.representant = v
        }
    }
}
