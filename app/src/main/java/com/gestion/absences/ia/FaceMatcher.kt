package com.gestion.absences.ia

/**
 * Comparaison des visages par similarité cosinus (étape 3 de la phase 2).
 *
 * Les embeddings étant normalisés, cosinus(a, b) = produit scalaire de a et b.
 * Similarité 1 = identiques ; 0 = sans rapport. (Distance cosinus = 1 - similarité.)
 */
object FaceMatcher {

    fun similarite(a: FloatArray, b: FloatArray): Float {
        require(a.size == b.size) { "Dimensions différentes : ${a.size} vs ${b.size} (modèle changé ?)" }
        var s = 0f
        for (i in a.indices) s += a[i] * b[i]
        return s
    }

    /** Meilleure similarité entre un visage et les 3 à 5 vecteurs enregistrés d'un étudiant. */
    fun meilleureSimilarite(visage: FloatArray, vecteurs: List<FloatArray>): Float =
        vecteurs.maxOfOrNull { similarite(visage, it) } ?: -1f

    data class Candidat(val visageIndex: Int, val etudiantId: String, val score: Float)

    /**
     * Associe les visages d'UNE image aux étudiants du groupe.
     * Règle : dans une même image, un étudiant ne peut correspondre qu'à un seul visage
     * (et inversement). On prend les meilleures paires d'abord (affectation gloutonne).
     *
     * @return pour chaque visage : le candidat retenu (score ≥ seuil) ou null ;
     *         et pour chaque visage, le meilleur étudiant même sous le seuil (suggestion).
     */
    fun associer(
        visages: List<FloatArray>,
        galerie: Map<String, List<FloatArray>>,
        seuil: Float
    ): Pair<Array<Candidat?>, Array<Candidat?>> {
        val toutes = ArrayList<Candidat>()
        val meilleurParVisage = arrayOfNulls<Candidat>(visages.size)
        visages.forEachIndexed { i, v ->
            for ((id, vecteurs) in galerie) {
                val c = Candidat(i, id, meilleureSimilarite(v, vecteurs))
                toutes += c
                if (meilleurParVisage[i] == null || c.score > meilleurParVisage[i]!!.score) meilleurParVisage[i] = c
            }
        }
        val retenus = arrayOfNulls<Candidat>(visages.size)
        val etudiantsPris = HashSet<String>()
        for (c in toutes.filter { it.score >= seuil }.sortedByDescending { it.score }) {
            if (retenus[c.visageIndex] == null && c.etudiantId !in etudiantsPris) {
                retenus[c.visageIndex] = c
                etudiantsPris += c.etudiantId
            }
        }
        return retenus to meilleurParVisage
    }
}
