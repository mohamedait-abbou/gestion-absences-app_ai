package com.gestion.absences.ui.prof

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.List
import androidx.compose.material.icons.filled.DateRange
import androidx.compose.material.icons.filled.Email
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Badge
import androidx.compose.material3.BadgedBox
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import coil.compose.AsyncImage
import com.gestion.absences.ServiceLocator
import com.gestion.absences.data.model.Absence
import com.gestion.absences.data.model.Reclamation
import com.gestion.absences.data.model.Seance
import com.gestion.absences.data.model.StatutAbsence
import com.gestion.absences.data.model.StatutReclamation
import com.gestion.absences.ui.common.BarreHaut
import com.gestion.absences.ui.common.ChampListe
import com.gestion.absences.ui.common.EtatVide
import com.gestion.absences.ui.common.LigneInfo
import com.gestion.absences.ui.common.Pastille
import com.gestion.absences.ui.common.TitreSection
import com.gestion.absences.ui.common.aujourdhui
import com.gestion.absences.ui.common.formaterDate
import com.gestion.absences.ui.common.messageErreur
import com.gestion.absences.ui.theme.Bleu
import com.gestion.absences.ui.theme.BleuClair
import com.gestion.absences.ui.theme.Orange
import com.gestion.absences.ui.theme.OrangeClair
import com.gestion.absences.ui.theme.Rouge
import com.gestion.absences.ui.theme.RougeClair
import com.gestion.absences.ui.theme.Vert
import com.gestion.absences.ui.theme.VertClair
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.emptyFlow
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch

class ProfViewModel : ViewModel() {
    private val profId = ServiceLocator.authRepository.currentUserId.orEmpty()

    val seances = (if (profId.isBlank()) emptyFlow<List<Seance>>() else ServiceLocator.seanceRepository.observerPourProf(profId))
        .catch { emit(emptyList()) }
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), emptyList())

    val absences = (if (profId.isBlank()) emptyFlow<List<Absence>>() else ServiceLocator.absenceRepository.observerPourProf(profId))
        .catch { emit(emptyList()) }
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), emptyList())

    val reclamations = (if (profId.isBlank()) emptyFlow<List<Reclamation>>() else ServiceLocator.reclamationRepository.observerPourProf(profId))
        .catch { emit(emptyList()) }
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), emptyList())

    var message by mutableStateOf<String?>(null)

    /** P-06 : accepter ou refuser une réclamation avec un commentaire. */
    fun repondre(r: Reclamation, acceptee: Boolean, commentaire: String) {
        viewModelScope.launch {
            runCatching { ServiceLocator.reclamationRepository.repondre(r, acceptee, commentaire) }
                .onSuccess { message = if (acceptee) "Réclamation acceptée : absence justifiée" else "Réclamation refusée" }
                .onFailure { message = messageErreur(it) }
        }
    }
}

private enum class OngletProf(val titre: String) { SEANCES("Séances"), HISTORIQUE("Historique"), RECLAMATIONS("Réclamations") }

@Composable
fun ProfHomeScreen(
    onFaireAppel: (String) -> Unit,
    onMotDePasse: () -> Unit,
    onDeconnexion: () -> Unit,
    vm: ProfViewModel = viewModel()
) {
    var onglet by rememberSaveable { mutableStateOf(OngletProf.SEANCES) }
    val reclamations by vm.reclamations.collectAsState()
    val enAttente = reclamations.count { it.statut == StatutReclamation.EN_ATTENTE }
    val snackbar = remember { SnackbarHostState() }
    LaunchedEffect(vm.message) { vm.message?.let { snackbar.showSnackbar(it); vm.message = null } }

    Scaffold(
        topBar = { BarreHaut("Espace professeur", onMotDePasse = onMotDePasse, onDeconnexion = onDeconnexion) },
        snackbarHost = { SnackbarHost(snackbar) },
        bottomBar = {
            NavigationBar {
                NavigationBarItem(onglet == OngletProf.SEANCES, { onglet = OngletProf.SEANCES },
                    { Icon(Icons.Default.DateRange, null) }, label = { Text("Séances") })
                NavigationBarItem(onglet == OngletProf.HISTORIQUE, { onglet = OngletProf.HISTORIQUE },
                    { Icon(Icons.AutoMirrored.Filled.List, null) }, label = { Text("Historique") })
                NavigationBarItem(onglet == OngletProf.RECLAMATIONS, { onglet = OngletProf.RECLAMATIONS },
                    {
                        BadgedBox(badge = { if (enAttente > 0) Badge { Text("$enAttente") } }) {
                            Icon(Icons.Default.Email, null)
                        }
                    },
                    label = { Text("Réclamations") })
            }
        }
    ) { padding ->
        Column(Modifier.padding(padding).fillMaxSize()) {
            when (onglet) {
                OngletProf.SEANCES -> OngletSeancesProf(vm, onFaireAppel)
                OngletProf.HISTORIQUE -> OngletHistorique(vm)
                OngletProf.RECLAMATIONS -> OngletReclamationsProf(vm)
            }
        }
    }
}

// ============================================================ P-01 : liste des séances

@Composable
private fun OngletSeancesProf(vm: ProfViewModel, onFaireAppel: (String) -> Unit) {
    val seances by vm.seances.collectAsState()
    val today = aujourdhui()
    val duJour = seances.filter { it.date == today }.sortedBy { it.heureDebut }
    val aVenir = seances.filter { it.date > today }.sortedWith(compareBy({ it.date }, { it.heureDebut }))
    val passees = seances.filter { it.date < today }.sortedWith(compareByDescending<Seance> { it.date }.thenByDescending { it.heureDebut })

    if (seances.isEmpty()) {
        EtatVide("Aucune séance programmée. L'administrateur crée les séances depuis son espace.")
        return
    }
    LazyColumn(contentPadding = PaddingValues(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        if (duJour.isNotEmpty()) {
            item { TitreSection("Aujourd'hui") }
            items(duJour, key = { it.id }) { CarteSeance(it, true, onFaireAppel) }
        }
        if (aVenir.isNotEmpty()) {
            item { TitreSection("À venir") }
            items(aVenir.take(10), key = { it.id }) { CarteSeance(it, false, onFaireAppel) }
        }
        if (passees.isNotEmpty()) {
            item { TitreSection("Passées") }
            items(passees, key = { it.id }) { CarteSeance(it, false, onFaireAppel) }
        }
    }
}

@Composable
private fun CarteSeance(s: Seance, miseEnAvant: Boolean, onFaireAppel: (String) -> Unit) {
    Card(
        Modifier.fillMaxWidth().clickable { onFaireAppel(s.id) },
        colors = CardDefaults.cardColors(containerColor = if (miseEnAvant) BleuClair else MaterialTheme.colorScheme.surface)
    ) {
        Row(Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text("${s.matiereNom} · ${s.groupeNom}", fontWeight = FontWeight.SemiBold)
                Text("${formaterDate(s.date)}, ${s.heureDebut} – ${s.heureFin}", style = MaterialTheme.typography.bodySmall)
            }
            if (s.appelFait) Pastille("Appel fait", VertClair, Vert)
            else Pastille("Faire l'appel", BleuClair, Bleu)
        }
    }
}

// ============================================================ P-05 : historique

@Composable
private fun OngletHistorique(vm: ProfViewModel) {
    val absences by vm.absences.collectAsState()
    val seances by vm.seances.collectAsState()
    val groupes = seances.map { it.groupeId to it.groupeNom }.distinct()
    var groupeId by remember { mutableStateOf<String?>(null) }
    var etudiant by remember { mutableStateOf<Pair<String, String>?>(null) }

    val duGroupe = absences.filter { groupeId == null || it.groupeId == groupeId }
    val etudiants = duGroupe.map { it.etudiantId to it.etudiantNom }.distinct().sortedBy { it.second }
    val filtrees = duGroupe.filter { etudiant == null || it.etudiantId == etudiant?.first }
        .sortedByDescending { it.date + it.heureDebut }

    Column(Modifier.padding(horizontal = 12.dp)) {
        LazyRow(horizontalArrangement = Arrangement.spacedBy(6.dp), modifier = Modifier.padding(vertical = 8.dp)) {
            item { FilterChip(groupeId == null, { groupeId = null; etudiant = null }, { Text("Tous les groupes") }) }
            items(groupes) { (id, nom) ->
                FilterChip(groupeId == id, { groupeId = id; etudiant = null }, { Text(nom) })
            }
        }
        ChampListe(
            "Étudiant", listOf<Pair<String, String>?>(null) + etudiants, etudiant,
            { it?.second ?: "Tous les étudiants" }, { etudiant = it },
            texteVide = "Tous les étudiants", modifier = Modifier.fillMaxWidth()
        )
        Spacer(Modifier.height(8.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Pastille("${filtrees.size} absence(s)", RougeClair, Rouge)
            Pastille("${filtrees.count { it.statut == StatutAbsence.JUSTIFIE }} justifiée(s)", VertClair, Vert)
        }
    }
    if (filtrees.isEmpty()) {
        EtatVide("Aucune absence enregistrée.")
        return
    }
    LazyColumn(contentPadding = PaddingValues(12.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
        items(filtrees, key = { it.id }) { a -> LigneAbsence(a) }
    }
}

@Composable
private fun LigneAbsence(a: Absence) {
    Card(Modifier.fillMaxWidth()) {
        Row(Modifier.padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(a.etudiantNom, fontWeight = FontWeight.SemiBold)
                Text("${a.matiereNom} · ${formaterDate(a.date)} ${a.heureDebut}", style = MaterialTheme.typography.bodySmall)
            }
            Column(horizontalAlignment = Alignment.End) {
                if (a.statut == StatutAbsence.JUSTIFIE) Pastille("Justifiée", VertClair, Vert)
                else Pastille("Absent", RougeClair, Rouge)
                Text(a.mode.name, style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.secondary)
            }
        }
    }
}

// ============================================================ P-06 : réclamations

@Composable
private fun OngletReclamationsProf(vm: ProfViewModel) {
    val reclamations by vm.reclamations.collectAsState()
    var seulementEnAttente by rememberSaveable { mutableStateOf(true) }
    val liste = reclamations
        .filter { !seulementEnAttente || it.statut == StatutReclamation.EN_ATTENTE }
        .sortedByDescending { it.date }

    Row(Modifier.padding(12.dp), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        FilterChip(seulementEnAttente, { seulementEnAttente = true }, { Text("En attente") })
        FilterChip(!seulementEnAttente, { seulementEnAttente = false }, { Text("Toutes") })
    }
    if (liste.isEmpty()) {
        EtatVide(if (seulementEnAttente) "Aucune réclamation en attente." else "Aucune réclamation.")
        return
    }
    LazyColumn(contentPadding = PaddingValues(12.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        items(liste, key = { it.id }) { r -> CarteReclamationProf(r, vm::repondre) }
    }
}

@Composable
private fun CarteReclamationProf(r: Reclamation, onRepondre: (Reclamation, Boolean, String) -> Unit) {
    var commentaire by remember(r.id) { mutableStateOf(r.reponseProf.orEmpty()) }
    var imageAgrandie by remember { mutableStateOf(false) }

    Card(Modifier.fillMaxWidth()) {
        Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(r.etudiantNom, fontWeight = FontWeight.SemiBold, modifier = Modifier.weight(1f))
                PastilleStatut(r.statut)
            }
            LigneInfo("Absence", "${r.matiereNom}, ${formaterDate(r.dateAbsence)}")
            Text("« ${r.message} »")
            r.justificatifUrl?.let { url ->
                AsyncImage(
                    model = url,
                    contentDescription = "Justificatif",
                    contentScale = ContentScale.Crop,
                    modifier = Modifier.fillMaxWidth().heightIn(max = 160.dp).clickable { imageAgrandie = true }
                )
                if (imageAgrandie) {
                    AlertDialog(
                        onDismissRequest = { imageAgrandie = false },
                        confirmButton = { TextButton(onClick = { imageAgrandie = false }) { Text("Fermer") } },
                        text = { AsyncImage(model = url, contentDescription = "Justificatif", modifier = Modifier.fillMaxWidth()) }
                    )
                }
            }
            if (r.statut == StatutReclamation.EN_ATTENTE) {
                OutlinedTextField(
                    commentaire, { commentaire = it },
                    label = { Text("Commentaire (facultatif)") },
                    modifier = Modifier.fillMaxWidth()
                )
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedButton(
                        onClick = { onRepondre(r, false, commentaire) },
                        modifier = Modifier.weight(1f),
                        colors = ButtonDefaults.outlinedButtonColors(contentColor = Rouge)
                    ) { Text("Refuser") }
                    Button(
                        onClick = { onRepondre(r, true, commentaire) },
                        modifier = Modifier.weight(1f),
                        colors = ButtonDefaults.buttonColors(containerColor = Vert)
                    ) { Text("Accepter") }
                }
            } else if (!r.reponseProf.isNullOrBlank()) {
                Text("Votre réponse : ${r.reponseProf}", style = MaterialTheme.typography.bodySmall)
            }
        }
    }
}

@Composable
fun PastilleStatut(statut: StatutReclamation) = when (statut) {
    StatutReclamation.EN_ATTENTE -> Pastille("En attente", OrangeClair, Orange)
    StatutReclamation.ACCEPTEE -> Pastille("Acceptée", VertClair, Vert)
    StatutReclamation.REFUSEE -> Pastille("Refusée", RougeClair, Rouge)
}
