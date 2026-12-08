package com.gestion.absences.ia

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** Tests de la comparaison cosinus et de l'association visages ↔ étudiants (sans téléphone). */
class FaceMatcherTest {

    private fun v(vararg x: Float) = FaceEmbedder.normaliser(x)

    @Test
    fun similariteDeVecteursIdentiquesVaut1() {
        val a = v(1f, 2f, 3f)
        assertEquals(1f, FaceMatcher.similarite(a, a), 1e-5f)
    }

    @Test
    fun similariteDeVecteursOrthogonauxVaut0() {
        assertEquals(0f, FaceMatcher.similarite(v(1f, 0f), v(0f, 1f)), 1e-5f)
    }

    @Test
    fun unEtudiantNeCorrespondQuAUnSeulVisageParImage() {
        val galerie = mapOf("ali" to listOf(v(1f, 0f, 0f)), "sara" to listOf(v(0f, 1f, 0f)))
        // deux visages proches d'Ali : seul le plus ressemblant lui est attribué
        val visages = listOf(v(1f, 0.1f, 0f), v(1f, 0.3f, 0f))
        val (retenus, _) = FaceMatcher.associer(visages, galerie, 0.6f)
        assertEquals("ali", retenus[0]?.etudiantId)
        assertNull(retenus[1])
    }

    @Test
    fun visageSousLeSeuilNonReconnuMaisSuggere() {
        val galerie = mapOf("ali" to listOf(v(1f, 0f, 0f)))
        val (retenus, meilleurs) = FaceMatcher.associer(listOf(v(1f, 1.2f, 0f)), galerie, 0.9f)
        assertNull(retenus[0])
        assertEquals("ali", meilleurs[0]?.etudiantId)
    }
}
