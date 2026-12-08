package com.gestion.absences.ui.admin

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.gestion.absences.ServiceLocator
import com.gestion.absences.data.model.Absence
import com.gestion.absences.data.model.Groupe
import com.gestion.absences.data.model.Matiere
import com.gestion.absences.data.model.Role
import com.gestion.absences.data.model.Seance
import com.gestion.absences.data.model.User
import com.gestion.absences.ui.common.messageErreur
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import java.time.LocalDate

/** ViewModel de l'espace administrateur : comptes, groupes, matières, séances, statistiques. */
class AdminViewModel : ViewModel() {

    private val users = ServiceLocator.userRepository
    private val referentiel = ServiceLocator.referentielRepository
    private val seancesRepo = ServiceLocator.seanceRepository
    private val absencesRepo = ServiceLocator.absenceRepository

    private fun <T> Flow<List<T>>.etat(): StateFlow<List<T>> =
        catch { emit(emptyList()) }.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), emptyList())

    val comptes = users.observerTous().etat()
    val groupes = referentiel.observerGroupes().etat()
    val matieres = referentiel.observerMatieres().etat()
    val seances = seancesRepo.observerToutes().etat()
    val absences = absencesRepo.observerToutes().etat()

    var message by mutableStateOf<String?>(null)

    private fun action(succes: String? = null, bloc: suspend () -> Unit) {
        viewModelScope.launch {
            runCatching { bloc() }
                .onSuccess { if (succes != null) message = succes }
                .onFailure { message = messageErreur(it) }
        }
    }

    // ---------------- Comptes (A-01, A-02)
    fun supprimerCompte(user: User) = action("Compte supprimé") { users.supprimer(user.id) }

    fun filtrerComptes(liste: List<User>, recherche: String, role: Role?, groupeId: String?): List<User> =
        liste.filter { u ->
            (role == null || u.role == role) &&
                (groupeId == null || u.groupeId == groupeId) &&
                (recherche.isBlank() || listOf(u.nom, u.prenom, u.email).any { it.contains(recherche.trim(), ignoreCase = true) })
        }

    // ---------------- Groupes et matières (A-03, A-04)
    fun enregistrerGroupe(g: Groupe) = action("Groupe enregistré") { referentiel.enregistrerGroupe(g) }
    fun supprimerGroupe(g: Groupe) = action("Groupe supprimé") { referentiel.supprimerGroupe(g.id) }
    fun enregistrerMatiere(m: Matiere) = action("Matière enregistrée") { referentiel.enregistrerMatiere(m) }
    fun supprimerMatiere(m: Matiere) = action("Matière supprimée") { referentiel.supprimerMatiere(m.id) }

    // ---------------- Séances
    /** Crée la séance, et la répète chaque semaine si nbSemaines > 1. */
    fun creerSeances(modele: Seance, nbSemaines: Int) = action("Séance(s) créée(s)") {
        val debut = LocalDate.parse(modele.date)
        repeat(nbSemaines.coerceIn(1, 20)) { i ->
            seancesRepo.enregistrer(modele.copy(id = "", date = debut.plusWeeks(i.toLong()).toString()))
        }
    }

    fun supprimerSeance(s: Seance) = action("Séance supprimée") { seancesRepo.supprimer(s.id) }

    // ---------------- Statistiques (A-06)
    data class Stats(
        val total: Int,
        val justifiees: Int,
        val parIa: Int,
        val parGroupe: List<Pair<String, Int>>,
        val parMatiere: List<Pair<String, Int>>,
        val topEtudiants: List<Pair<String, Int>>,
        val seancesFaites: Int,
        val seancesTotal: Int
    )

    fun calculerStats(absences: List<Absence>, groupes: List<Groupe>, seances: List<Seance>): Stats {
        val nomsGroupes = groupes.associate { it.id to it.nom }
        return Stats(
            total = absences.size,
            justifiees = absences.count { it.statut.name == "JUSTIFIE" },
            parIa = absences.count { it.mode.name == "IA" },
            parGroupe = absences.groupingBy { nomsGroupes[it.groupeId] ?: "?" }.eachCount()
                .toList().sortedByDescending { it.second },
            parMatiere = absences.groupingBy { it.matiereNom.ifBlank { "?" } }.eachCount()
                .toList().sortedByDescending { it.second },
            topEtudiants = absences.groupingBy { it.etudiantNom.ifBlank { it.etudiantId } }.eachCount()
                .toList().sortedByDescending { it.second }.take(5),
            seancesFaites = seances.count { it.appelFait },
            seancesTotal = seances.size
        )
    }
}
