package com.gestion.absences.ui.etudiant

import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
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
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Email
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.Warning
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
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
import com.gestion.absences.data.model.StatutAbsence
import com.gestion.absences.data.model.StatutReclamation
import com.gestion.absences.ui.common.BarreHaut
import com.gestion.absences.ui.common.ChampListe
import com.gestion.absences.ui.common.EtatVide
import com.gestion.absences.ui.common.MessageErreur
import com.gestion.absences.ui.common.Pastille
import com.gestion.absences.ui.common.TitreSection
import com.gestion.absences.ui.common.formaterDate
import com.gestion.absences.ui.common.messageErreur
import com.gestion.absences.ui.prof.PastilleStatut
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

/** Seuil d'alerte d'absences non justifiées (E-05). Même valeur que dans la Cloud Function. */
const val SEUIL_ABSENCES = 5

class EtudiantViewModel : ViewModel() {
    val etudiantId = ServiceLocator.authRepository.currentUserId.orEmpty()

    val absences = (if (etudiantId.isBlank()) emptyFlow<List<Absence>>() else ServiceLocator.absenceRepository.observerPourEtudiant(etudiantId))
        .catch { emit(emptyList()) }
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), emptyList())

    val reclamations = (if (etudiantId.isBlank()) emptyFlow<List<Reclamation>>() else ServiceLocator.reclamationRepository.observerPourEtudiant(etudiantId))
        .catch { emit(emptyList()) }
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), emptyList())

    var envoi by mutableStateOf(false)
        private set
    var erreur by mutableStateOf<String?>(null)

    /** E-03 : envoi de la réclamation avec photo du justificatif (Firebase Storage). */
    fun envoyerReclamation(absence: Absence, message: String, photo: Uri?, onTermine: () -> Unit) {
        if (message.isBlank()) {
            erreur = "Expliquez votre situation dans le message."
            return
        }
        envoi = true
        erreur = null
        viewModelScope.launch {
            val nom = ServiceLocator.session.value?.nomComplet.orEmpty()
            runCatching { ServiceLocator.reclamationRepository.envoyer(absence, message, photo, nom) }
                .onSuccess { onTermine() }
                .onFailure { erreur = messageErreur(it) }
            envoi = false
        }
    }
}

private fun Absence.ordre() = date + heureDebut

// ============================================================ Accueil étudiant

@Composable
fun EtudiantHomeScreen(
    onReclamer: (String?) -> Unit,
    onMotDePasse: () -> Unit,
    onDeconnexion: () -> Unit,
    vm: EtudiantViewModel = viewModel()
) {
    var ongletReclamations by rememberSaveable { mutableStateOf(false) }
    Scaffold(
        topBar = { BarreHaut("Mon espace", onMotDePasse = onMotDePasse, onDeconnexion = onDeconnexion) },
        bottomBar = {
            NavigationBar {
                NavigationBarItem(!ongletReclamations, { ongletReclamations = false },
                    { Icon(Icons.Default.Home, null) }, label = { Text("Mes absences") })
                NavigationBarItem(ongletReclamations, { ongletReclamations = true },
                    { Icon(Icons.Default.Email, null) }, label = { Text("Réclamations") })
            }
        }
    ) { padding ->
        Column(Modifier.padding(padding).fillMaxSize()) {
            if (ongletReclamations) MesReclamations(vm) else MesAbsences(vm, onReclamer)
        }
    }
}

// ============================================================ E-01 (+ E-05) : mes absences

@Composable
private fun MesAbsences(vm: EtudiantViewModel, onReclamer: (String?) -> Unit) {
    val absences by vm.absences.collectAsState()
    val triees = absences.sortedByDescending { it.ordre() }
    val nonJustifiees = absences.count { it.statut == StatutAbsence.ABSENT }
    val justifiees = absences.size - nonJustifiees
    val parMatiere = absences.groupBy { it.matiereNom }
        .map { (matiere, liste) -> Triple(matiere, liste.size, liste.maxOf { it.date }) }
        .sortedByDescending { it.second }
    var detailMatiere by remember { mutableStateOf<String?>(null) }

    LazyColumn(contentPadding = PaddingValues(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        // Alerte de seuil (E-05)
        if (nonJustifiees >= SEUIL_ABSENCES) item {
            Card(colors = CardDefaults.cardColors(containerColor = RougeClair), modifier = Modifier.fillMaxWidth()) {
                Row(Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.Warning, null, tint = Rouge)
                    Text(
                        "  Attention : $nonJustifiees absences non justifiées (seuil : $SEUIL_ABSENCES).",
                        color = Rouge, fontWeight = FontWeight.SemiBold
                    )
                }
            }
        }
        // Dernière absence mise en avant
        triees.firstOrNull()?.let { derniere ->
            item {
                Card(colors = CardDefaults.cardColors(containerColor = BleuClair), modifier = Modifier.fillMaxWidth()) {
                    Column(Modifier.padding(14.dp)) {
                        Text("Dernière absence", fontWeight = FontWeight.SemiBold, color = Bleu)
                        Text("${derniere.matiereNom} · ${formaterDate(derniere.date)}, ${derniere.heureDebut}")
                    }
                }
            }
        }
        item {
            Card(Modifier.fillMaxWidth()) {
                Column(Modifier.padding(14.dp)) {
                    Text("${absences.size} absence(s) au total", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
                    Text("dont $justifiees justifiée(s)", color = MaterialTheme.colorScheme.secondary)
                }
            }
        }
        if (absences.isEmpty()) item {
            Text("Aucune absence. Continuez comme ça !", modifier = Modifier.padding(16.dp), color = MaterialTheme.colorScheme.secondary)
        }
        if (parMatiere.isNotEmpty()) item { TitreSection("Par matière") }
        items(parMatiere, key = { it.first }) { (matiere, nb, derniere) ->
            Column {
                Card(Modifier.fillMaxWidth().clickable { detailMatiere = if (detailMatiere == matiere) null else matiere }) {
                    Row(Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                        Column(Modifier.weight(1f)) {
                            Text(matiere, fontWeight = FontWeight.SemiBold)
                            Text("Dernière : ${formaterDate(derniere)}", style = MaterialTheme.typography.bodySmall)
                        }
                        Text("$nb", style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold)
                    }
                }
                if (detailMatiere == matiere) {
                    triees.filter { it.matiereNom == matiere }.forEach { a ->
                        Row(
                            Modifier.fillMaxWidth().padding(start = 16.dp, top = 6.dp, end = 4.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text("${formaterDate(a.date)}, ${a.heureDebut}", modifier = Modifier.weight(1f))
                            if (a.statut == StatutAbsence.JUSTIFIE) Pastille("Justifiée", VertClair, Vert)
                            else TextButton(onClick = { onReclamer(a.id) }) { Text("Réclamer") }
                        }
                    }
                }
            }
        }
        if (nonJustifiees > 0) item {
            Button(onClick = { onReclamer(null) }, modifier = Modifier.fillMaxWidth().padding(top = 8.dp).height(50.dp)) {
                Text("Réclamer une absence")
            }
        }
    }
}

// ============================================================ E-04 : suivi des réclamations

@Composable
private fun MesReclamations(vm: EtudiantViewModel) {
    val reclamations by vm.reclamations.collectAsState()
    if (reclamations.isEmpty()) {
        EtatVide("Vous n'avez envoyé aucune réclamation.")
        return
    }
    LazyColumn(contentPadding = PaddingValues(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        items(reclamations.sortedByDescending { it.date }, key = { it.id }) { r -> CarteReclamation(r) }
    }
}

@Composable
private fun CarteReclamation(r: Reclamation) {
    Card(Modifier.fillMaxWidth()) {
        Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text("${r.matiereNom} · ${formaterDate(r.dateAbsence)}", fontWeight = FontWeight.SemiBold, modifier = Modifier.weight(1f))
                PastilleStatut(r.statut)
            }
            Text(r.message, style = MaterialTheme.typography.bodyMedium)
            if (!r.reponseProf.isNullOrBlank()) {
                Card(colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)) {
                    Text("Réponse du professeur : ${r.reponseProf}", modifier = Modifier.padding(10.dp))
                }
            } else if (r.statut == StatutReclamation.EN_ATTENTE) {
                Text("En attente de la réponse du professeur.", style = MaterialTheme.typography.bodySmall, color = Orange)
            }
        }
    }
}

// ============================================================ E-03 : nouvelle réclamation

@Composable
fun NouvelleReclamationScreen(
    absenceId: String?,
    onRetour: () -> Unit,
    vm: EtudiantViewModel = viewModel()
) {
    val absences by vm.absences.collectAsState()
    val reclamations by vm.reclamations.collectAsState()
    // Absences réclamables : non justifiées et sans réclamation déjà en attente.
    val enAttente = reclamations.filter { it.statut == StatutReclamation.EN_ATTENTE }.map { it.absenceId }.toSet()
    val reclamables = absences
        .filter { it.statut == StatutAbsence.ABSENT && it.id !in enAttente }
        .sortedByDescending { it.ordre() }

    var absence by remember { mutableStateOf<Absence?>(null) }
    if (absence == null && absenceId != null) absence = reclamables.firstOrNull { it.id == absenceId }
    var message by rememberSaveable { mutableStateOf("") }
    var photo by remember { mutableStateOf<Uri?>(null) }
    val choisirPhoto = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri ->
        if (uri != null) photo = uri
    }

    Scaffold(topBar = { BarreHaut("Nouvelle réclamation", onRetour = onRetour) }) { padding ->
        Column(
            Modifier.padding(padding).padding(16.dp).verticalScroll(rememberScrollState()),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            if (reclamables.isEmpty()) {
                Card(colors = CardDefaults.cardColors(containerColor = OrangeClair)) {
                    Text("Aucune absence à réclamer (déjà justifiées ou réclamation en cours).", modifier = Modifier.padding(12.dp))
                }
            }
            ChampListe(
                "Absence concernée", reclamables, absence,
                { "${it.matiereNom} · ${formaterDate(it.date)}, ${it.heureDebut}" },
                { absence = it },
                modifier = Modifier.fillMaxWidth()
            )
            OutlinedTextField(
                message, { message = it },
                label = { Text("Message") },
                placeholder = { Text("Expliquez votre situation…") },
                minLines = 4,
                modifier = Modifier.fillMaxWidth()
            )
            Text("Justificatif", fontWeight = FontWeight.Medium)
            OutlinedButton(
                onClick = { choisirPhoto.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)) },
                modifier = Modifier.fillMaxWidth()
            ) { Text(if (photo == null) "Joindre une photo" else "Changer la photo") }
            photo?.let {
                AsyncImage(
                    model = it, contentDescription = "Justificatif",
                    contentScale = ContentScale.Crop,
                    modifier = Modifier.fillMaxWidth().heightIn(max = 220.dp)
                )
                TextButton(onClick = { photo = null }) { Text("Retirer la photo") }
            }
            MessageErreur(vm.erreur)
            Spacer(Modifier.height(4.dp))
            Button(
                onClick = { absence?.let { vm.envoyerReclamation(it, message, photo, onRetour) } },
                enabled = absence != null && !vm.envoi,
                modifier = Modifier.fillMaxWidth().height(50.dp)
            ) {
                if (vm.envoi) CircularProgressIndicator(Modifier.size(22.dp), strokeWidth = 2.dp)
                else Text("Envoyer")
            }
        }
    }
}
