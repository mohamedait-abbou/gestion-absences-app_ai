package com.gestion.absences.ui.prof

import android.widget.Toast
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Done
import androidx.compose.material.icons.filled.Face
import androidx.compose.material.icons.filled.Warning
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import com.gestion.absences.ServiceLocator
import com.gestion.absences.data.model.EtudiantReconnu
import com.gestion.absences.data.model.ModeSaisie
import com.gestion.absences.data.model.ResultatAppel
import com.gestion.absences.data.model.Seance
import com.gestion.absences.data.model.User
import com.gestion.absences.data.model.VisageInconnu
import com.gestion.absences.ui.common.BarreHaut
import com.gestion.absences.ui.common.Chargement
import com.gestion.absences.ui.common.ChampListe
import com.gestion.absences.ui.common.DialogueConfirmation
import com.gestion.absences.ui.common.MessageErreur
import com.gestion.absences.ui.common.Pastille
import com.gestion.absences.ui.common.TitreSection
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
import kotlinx.coroutines.launch

/**
 * Écran "Appel / Résultat de l'appel" (P-02, P-04).
 *
 * Point de jonction entre l'appel manuel et le module IA : quand le module IA a
 * terminé, il dépose un ResultatAppel dans ServiceLocator.resultatAppelEnAttente,
 * cet écran le récupère et pré-remplit les présences. Le professeur corrige puis
 * valide : c'est seulement à ce moment que les absences sont enregistrées.
 */
class AppelViewModel(private val seanceId: String) : ViewModel() {

    var seance by mutableStateOf<Seance?>(null)
        private set
    var etudiants by mutableStateOf<List<User>>(emptyList())
        private set
    var chargement by mutableStateOf(true)
        private set
    var enregistrement by mutableStateOf(false)
        private set
    var erreur by mutableStateOf<String?>(null)
        private set

    /** etudiantId -> présent ? */
    val presences = mutableStateMapOf<String, Boolean>()
    var mode by mutableStateOf(ModeSaisie.MANUEL)
        private set
    /** Infos IA par étudiant reconnu (pour afficher "reconnu dans N images"). */
    var reconnus by mutableStateOf<Map<String, EtudiantReconnu>>(emptyMap())
        private set
    var visagesInconnus by mutableStateOf<List<VisageInconnu>>(emptyList())
        private set
    var imagesAnalysees by mutableStateOf(0)
        private set

    init {
        viewModelScope.launch {
            runCatching {
                val s = ServiceLocator.seanceRepository.recuperer(seanceId)
                    ?: throw IllegalStateException("Séance introuvable")
                seance = s
                etudiants = ServiceLocator.userRepository.etudiantsDuGroupe(s.groupeId)
                // Par défaut tout le monde est présent ; si l'appel a déjà été fait, on reprend les absences.
                val dejaAbsents = if (s.appelFait)
                    ServiceLocator.absenceRepository.pourSeance(s.id, s.profId).map { it.etudiantId }.toSet()
                else emptySet()
                etudiants.forEach { presences[it.id] = it.id !in dejaAbsents }
            }.onFailure { erreur = messageErreur(it) }
            chargement = false

            // Résultat du module IA (déposé par l'écran vidéo).
            ServiceLocator.resultatAppelEnAttente.collect { resultat ->
                if (resultat != null && resultat.seanceId == seanceId) {
                    appliquerResultatIa(resultat)
                    ServiceLocator.resultatAppelEnAttente.value = null
                }
            }
        }
    }

    private fun appliquerResultatIa(r: ResultatAppel) {
        mode = ModeSaisie.IA
        reconnus = r.presents.associateBy { it.etudiantId }
        visagesInconnus = r.visagesInconnus
        imagesAnalysees = r.imagesAnalysees
        etudiants.forEach { presences[it.id] = it.id in reconnus }
    }

    fun basculer(etudiantId: String, present: Boolean) {
        presences[etudiantId] = present
    }

    fun tousPresents() = etudiants.forEach { presences[it.id] = true }

    /** Le professeur associe un visage non reconnu à un étudiant : il devient présent. */
    fun associer(visage: VisageInconnu, etudiant: User) {
        presences[etudiant.id] = true
        visagesInconnus = visagesInconnus - visage
    }

    fun ignorer(visage: VisageInconnu) {
        visagesInconnus = visagesInconnus - visage
    }

    val nbPresents get() = presences.count { it.value }
    val nbAbsents get() = presences.count { !it.value }

    fun valider(onTermine: (String) -> Unit) {
        val s = seance ?: return
        enregistrement = true
        viewModelScope.launch {
            val absents = presences.filterValues { !it }.keys
            runCatching { ServiceLocator.absenceRepository.enregistrerAppel(s, etudiants, absents, mode) }
                .onSuccess { synchronise ->
                    // On libère les images des visages (confidentialité).
                    visagesInconnus = emptyList()
                    onTermine(
                        if (synchronise) "Appel enregistré"
                        else "Pas de réseau : appel gardé sur le téléphone, il sera envoyé automatiquement."
                    )
                }
                .onFailure { erreur = messageErreur(it) }
            enregistrement = false
        }
    }
}

@Composable
fun AppelScreen(
    seanceId: String,
    onVideo: () -> Unit,
    onTermine: () -> Unit,
    onRetour: () -> Unit
) {
    val vm: AppelViewModel = viewModel(key = "appel-$seanceId") { AppelViewModel(seanceId) }
    var confirmer by remember { mutableStateOf(false) }
    val context = LocalContext.current

    Scaffold(
        topBar = { BarreHaut("Appel", onRetour = onRetour) },
        bottomBar = {
            if (!vm.chargement && vm.seance != null) {
                Surface(shadowElevation = 8.dp) {
                    Column(Modifier.padding(12.dp)) {
                        MessageErreur(vm.erreur)
                        Button(
                            onClick = { confirmer = true },
                            enabled = !vm.enregistrement && vm.etudiants.isNotEmpty(),
                            modifier = Modifier.fillMaxWidth().height(52.dp)
                        ) {
                            if (vm.enregistrement) CircularProgressIndicator(Modifier.size(22.dp), strokeWidth = 2.dp)
                            else {
                                Icon(Icons.Default.Done, null)
                                Text("  Valider l'appel (${vm.nbAbsents} absent(s))")
                            }
                        }
                    }
                }
            }
        }
    ) { padding ->
        if (vm.chargement) {
            Chargement(Modifier.padding(padding))
            return@Scaffold
        }
        val s = vm.seance
        if (s == null) {
            Column(Modifier.padding(padding).padding(20.dp)) { MessageErreur(vm.erreur ?: "Séance introuvable") }
            return@Scaffold
        }
        LazyColumn(
            Modifier.padding(padding),
            contentPadding = PaddingValues(12.dp),
            verticalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            item {
                Card(colors = CardDefaults.cardColors(containerColor = BleuClair), modifier = Modifier.fillMaxWidth()) {
                    Column(Modifier.padding(14.dp)) {
                        Text("${s.matiereNom} · ${s.groupeNom}", fontWeight = FontWeight.Bold, color = Bleu)
                        Text("${formaterDate(s.date)}, ${s.heureDebut} – ${s.heureFin}")
                        Spacer(Modifier.height(6.dp))
                        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            Pastille("${vm.nbPresents} présent(s)", VertClair, Vert)
                            Pastille("${vm.nbAbsents} absent(s)", RougeClair, Rouge)
                            if (vm.mode == ModeSaisie.IA) Pastille("IA · ${vm.imagesAnalysees} images", OrangeClair, Orange)
                        }
                    }
                }
            }
            item {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.padding(vertical = 4.dp)) {
                    OutlinedButton(onClick = vm::tousPresents, modifier = Modifier.weight(1f)) { Text("Tous présents") }
                    Button(onClick = onVideo, modifier = Modifier.weight(1f)) {
                        Icon(Icons.Default.Face, null)
                        Text(" Vidéo IA")
                    }
                }
            }

            // Visages vus par la caméra mais non reconnus : le prof les associe à la main.
            if (vm.visagesInconnus.isNotEmpty()) {
                item { TitreSection("Visages non reconnus (${vm.visagesInconnus.size})") }
                items(vm.visagesInconnus, key = { it.id }) { visage ->
                    CarteVisageInconnu(
                        visage = visage,
                        candidats = vm.etudiants.filter { vm.presences[it.id] != true },
                        suggestion = vm.etudiants.firstOrNull { it.id == visage.suggestionEtudiantId },
                        onAssocier = { vm.associer(visage, it) },
                        onIgnorer = { vm.ignorer(visage) }
                    )
                }
            }

            item { TitreSection("Étudiants (${vm.etudiants.size})") }
            if (vm.etudiants.isEmpty()) item { Text("Aucun étudiant dans ce groupe.") }
            items(vm.etudiants, key = { it.id }) { e ->
                val present = vm.presences[e.id] ?: true
                val ia = vm.reconnus[e.id]
                Card(
                    Modifier.fillMaxWidth(),
                    colors = CardDefaults.cardColors(containerColor = if (present) MaterialTheme.colorScheme.surface else RougeClair)
                ) {
                    Row(Modifier.padding(horizontal = 14.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                        Column(Modifier.weight(1f)) {
                            Text(e.nomComplet, fontWeight = FontWeight.Medium)
                            when {
                                vm.mode == ModeSaisie.IA && ia != null -> Text(
                                    "Reconnu dans ${ia.nbImages} image(s) · ${(ia.scoreMax * 100).toInt()} %",
                                    style = MaterialTheme.typography.bodySmall, color = Vert
                                )
                                vm.mode == ModeSaisie.IA && !e.visageEnregistre -> Text(
                                    "Visage non enregistré", style = MaterialTheme.typography.bodySmall, color = Orange
                                )
                                vm.mode == ModeSaisie.IA -> Text(
                                    "Non reconnu", style = MaterialTheme.typography.bodySmall, color = Rouge
                                )
                            }
                        }
                        Text(if (present) "Présent" else "Absent", color = if (present) Vert else Rouge)
                        Spacer(Modifier.width(8.dp))
                        Switch(checked = present, onCheckedChange = { vm.basculer(e.id, it) })
                    }
                }
            }
        }
    }

    if (confirmer) {
        DialogueConfirmation(
            titre = "Valider l'appel",
            texte = "${vm.nbPresents} présent(s), ${vm.nbAbsents} absent(s). Les étudiants absents seront notifiés.",
            onConfirmer = {
                confirmer = false
                vm.valider { msg ->
                    Toast.makeText(context, msg, Toast.LENGTH_LONG).show()
                    onTermine()
                }
            },
            onAnnuler = { confirmer = false },
            libelleConfirmer = "Valider"
        )
    }
}

@Composable
private fun CarteVisageInconnu(
    visage: VisageInconnu,
    candidats: List<User>,
    suggestion: User?,
    onAssocier: (User) -> Unit,
    onIgnorer: () -> Unit
) {
    Card(Modifier.fillMaxWidth(), colors = CardDefaults.cardColors(containerColor = OrangeClair)) {
        Row(Modifier.padding(10.dp), verticalAlignment = Alignment.CenterVertically) {
            Image(
                bitmap = visage.recadrage.asImageBitmap(),
                contentDescription = "Visage non reconnu",
                contentScale = ContentScale.Crop,
                modifier = Modifier.size(64.dp).clip(RoundedCornerShape(8.dp))
            )
            Spacer(Modifier.width(10.dp))
            Column(Modifier.weight(1f)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.Warning, null, tint = Orange, modifier = Modifier.size(16.dp))
                    Text(" Vu dans ${visage.nbImages} image(s)", style = MaterialTheme.typography.bodySmall)
                }
                ChampListe(
                    libelle = "Associer à",
                    options = candidats,
                    selection = null,
                    texteOption = { it.nomComplet },
                    onSelection = onAssocier,
                    texteVide = suggestion?.let { "Peut-être ${it.nomComplet} ?" } ?: "Choisir un étudiant",
                    modifier = Modifier.fillMaxWidth()
                )
                TextButton(onClick = onIgnorer) { Text("Ignorer") }
            }
        }
    }
}
