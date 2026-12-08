package com.gestion.absences.data.repository

import com.gestion.absences.data.asFlow
import com.gestion.absences.data.model.Groupe
import com.gestion.absences.data.model.Matiere
import com.gestion.absences.data.model.Seance
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.firestore.Query
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.tasks.await

/** Groupes et matières (A-03), affectation prof ↔ matière ↔ groupe (A-04). */
class ReferentielRepository(private val db: FirebaseFirestore) {

    private val groupes = db.collection("groupes")
    private val matieres = db.collection("matieres")

    fun observerGroupes(): Flow<List<Groupe>> = groupes.orderBy("nom").asFlow()
    fun observerMatieres(): Flow<List<Matiere>> = matieres.orderBy("nom").asFlow()

    suspend fun enregistrerGroupe(groupe: Groupe) {
        if (groupe.id.isBlank()) groupes.add(groupe).await()
        else groupes.document(groupe.id).set(groupe).await()
    }

    suspend fun supprimerGroupe(id: String) {
        groupes.document(id).delete().await()
    }

    suspend fun enregistrerMatiere(matiere: Matiere) {
        if (matiere.id.isBlank()) matieres.add(matiere).await()
        else matieres.document(matiere.id).set(matiere).await()
    }

    suspend fun supprimerMatiere(id: String) {
        matieres.document(id).delete().await()
    }
}

/** Séances de cours (créées par l'administrateur, consultées par le professeur en P-01). */
class SeanceRepository(private val db: FirebaseFirestore) {

    private val seances = db.collection("seances")

    fun observerToutes(): Flow<List<Seance>> =
        seances.orderBy("date", Query.Direction.DESCENDING).asFlow()

    fun observerPourProf(profId: String): Flow<List<Seance>> =
        seances.whereEqualTo("profId", profId).asFlow()

    suspend fun recuperer(id: String): Seance? =
        seances.document(id).get().await().toObject(Seance::class.java)

    suspend fun enregistrer(seance: Seance) {
        if (seance.id.isBlank()) seances.add(seance).await()
        else seances.document(seance.id).set(seance).await()
    }

    suspend fun supprimer(id: String) {
        seances.document(id).delete().await()
    }
}
