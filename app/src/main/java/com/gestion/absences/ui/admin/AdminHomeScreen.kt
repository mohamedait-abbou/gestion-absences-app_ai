package com.gestion.absences.ui.admin

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.List
import androidx.compose.material.icons.filled.AccountBox
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.DateRange
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.Face
import androidx.compose.material.icons.filled.Info
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Checkbox
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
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
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.viewmodel.compose.viewModel
import com.gestion.absences.data.model.Groupe
import com.gestion.absences.data.model.Matiere
import com.gestion.absences.data.model.Role
import com.gestion.absences.data.model.Seance
import com.gestion.absences.data.model.User
import com.gestion.absences.ui.common.BarreHaut
import com.gestion.absences.ui.common.ChampListe
import com.gestion.absences.ui.common.DialogueConfirmation
import com.gestion.absences.ui.common.EtatVide
import com.gestion.absences.ui.common.MessageErreur
import com.gestion.absences.ui.common.Pastille
import com.gestion.absences.ui.common.TitreSection
import com.gestion.absences.ui.common.aujourdhui
import com.gestion.absences.ui.common.formaterDate
import com.gestion.absences.ui.theme.BleuClair
import com.gestion.absences.ui.theme.Bleu
import com.gestion.absences.ui.theme.Vert
import com.gestion.absences.ui.theme.VertClair
import java.time.LocalDate
import java.time.LocalTime

private enum class OngletAdmin(val titre: String, val icone: ImageVector) {
    COMPTES("Comptes", Icons.Default.Person),
    GROUPES("Groupes", Icons.Default.AccountBox),
    MATIERES("Matières", Icons.AutoMirrored.Filled.List),
    SEANCES("Séances", Icons.Default.DateRange),
    STATS("Stats", Icons.Default.Info)
}

@Composable
fun AdminHomeScreen(
    onOuvrirCompte: (String?) -> Unit,
    onEnregistrerVisage: (String) -> Unit,
    onMotDePasse: () -> Unit,
    onDeconnexion: () -> Unit,
    vm: AdminViewModel = viewModel()
) {
    var onglet by rememberSaveable { mutableStateOf(OngletAdmin.COMPTES) }
    var dialogueAjout by remember { mutableStateOf(false) }
    val snackbar = remember { SnackbarHostState() }

    LaunchedEffect(vm.message) {
        vm.message?.let { snackbar.showSnackbar(it); vm.message = null }
    }

    Scaffold(
        topBar = { BarreHaut("Administration", onMotDePasse = onMotDePasse, onDeconnexion = onDeconnexion) },
        snackbarHost = { SnackbarHost(snackbar) },
        bottomBar = {
            NavigationBar {
                OngletAdmin.entries.forEach {
                    NavigationBarItem(
                        selected = onglet == it,
                        onClick = { onglet = it },
                        icon = { Icon(it.icone, null) },
                        label = { Text(it.titre) }
                    )
                }
            }
        },
        floatingActionButton = {
            if (onglet != OngletAdmin.STATS) {
                FloatingActionButton(onClick = {
                    if (onglet == OngletAdmin.COMPTES) onOuvrirCompte(null) else dialogueAjout = true
                }) { Icon(Icons.Default.Add, "Ajouter") }
            }
        }
    ) { padding ->
        Column(Modifier.padding(padding).fillMaxSize()) {
            when (onglet) {
                OngletAdmin.COMPTES -> OngletComptes(vm, onOuvrirCompte, onEnregistrerVisage)
                OngletAdmin.GROUPES -> OngletGroupes(vm, dialogueAjout) { dialogueAjout = false }
                OngletAdmin.MATIERES -> OngletMatieres(vm, dialogueAjout) { dialogueAjout = false }
                OngletAdmin.SEANCES -> OngletSeances(vm, dialogueAjout) { dialogueAjout = false }
                OngletAdmin.STATS -> OngletStats(vm)
            }
        }
    }
}

// ============================================================ Comptes (A-01, A-02)

@Composable
private fun OngletComptes(vm: AdminViewModel, onOuvrir: (String?) -> Unit, onVisage: (String) -> Unit) {
    val comptes by vm.comptes.collectAsState()
    val groupes by vm.groupes.collectAsState()
    var recherche by rememberSaveable { mutableStateOf("") }
    var role by remember { mutableStateOf<Role?>(null) }
    var groupe by remember { mutableStateOf<Groupe?>(null) }
    var aSupprimer by remember { mutableStateOf<User?>(null) }
    val nomsGroupes = groupes.associate { it.id to it.nom }

    val filtres = vm.filtrerComptes(comptes, recherche, role, groupe?.id)

    Column(Modifier.padding(horizontal = 12.dp)) {
        OutlinedTextField(
            value = recherche, onValueChange = { recherche = it },
            leadingIcon = { Icon(Icons.Default.Search, null) },
            placeholder = { Text("Rechercher un nom, un email…") },
            singleLine = true,
            modifier = Modifier.fillMaxWidth().padding(top = 8.dp)
        )
        LazyRow(horizontalArrangement = Arrangement.spacedBy(6.dp), modifier = Modifier.padding(vertical = 6.dp)) {
            item { FilterChip(role == null, { role = null }, { Text("Tous") }) }
            item { FilterChip(role == Role.PROF, { role = Role.PROF }, { Text("Professeurs") }) }
            item { FilterChip(role == Role.ETUDIANT, { role = Role.ETUDIANT }, { Text("Étudiants") }) }
            item { FilterChip(role == Role.ADMIN, { role = Role.ADMIN }, { Text("Admins") }) }
        }
        ChampListe(
            libelle = "Groupe",
            options = listOf<Groupe?>(null) + groupes,
            selection = groupe,
            texteOption = { it?.nom ?: "Tous les groupes" },
            onSelection = { groupe = it },
            texteVide = "Tous les groupes",
            modifier = Modifier.fillMaxWidth()
        )
    }
    if (filtres.isEmpty()) EtatVide("Aucun compte. Appuyez sur + pour en créer un.")
    LazyColumn(contentPadding = PaddingValues(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        items(filtres, key = { it.id }) { u ->
            Card(Modifier.fillMaxWidth().clickable { onOuvrir(u.id) }) {
                Row(Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text(u.nomComplet, fontWeight = FontWeight.SemiBold)
                        Text(u.email, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.secondary)
                        Spacer(Modifier.height(4.dp))
                        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            Pastille(u.role.libelle(), BleuClair, Bleu)
                            u.groupeId?.let { nomsGroupes[it] }?.let { Pastille(it, BleuClair, Bleu) }
                            if (u.role == Role.ETUDIANT && u.visageEnregistre) Pastille("Visage ✓", VertClair, Vert)
                        }
                    }
                    if (u.role == Role.ETUDIANT) {
                        IconButton(onClick = { onVisage(u.id) }) { Icon(Icons.Default.Face, "Enregistrer le visage") }
                    }
                    IconButton(onClick = { aSupprimer = u }) { Icon(Icons.Default.Delete, "Supprimer") }
                }
            }
        }
    }
    aSupprimer?.let { u ->
        DialogueConfirmation(
            titre = "Supprimer le compte",
            texte = "Supprimer ${u.nomComplet} ? Son compte de connexion et ses données de visage seront effacés.",
            libelleConfirmer = "Supprimer",
            onConfirmer = { vm.supprimerCompte(u); aSupprimer = null },
            onAnnuler = { aSupprimer = null }
        )
    }
}

fun Role.libelle() = when (this) {
    Role.ADMIN -> "Admin"
    Role.PROF -> "Professeur"
    Role.ETUDIANT -> "Étudiant"
}

// ============================================================ Groupes (A-03)

@Composable
private fun OngletGroupes(vm: AdminViewModel, ajout: Boolean, fermerAjout: () -> Unit) {
    val groupes by vm.groupes.collectAsState()
    val comptes by vm.comptes.collectAsState()
    var edition by remember { mutableStateOf<Groupe?>(null) }
    var aSupprimer by remember { mutableStateOf<Groupe?>(null) }

    if (groupes.isEmpty()) EtatVide("Aucun groupe. Appuyez sur + pour en créer un.")
    LazyColumn(contentPadding = PaddingValues(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        items(groupes, key = { it.id }) { g ->
            val effectif = comptes.count { it.groupeId == g.id && it.role == Role.ETUDIANT }
            Card(Modifier.fillMaxWidth().clickable { edition = g }) {
                Row(Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text(g.nom, fontWeight = FontWeight.SemiBold)
                        Text("${g.filiere} · ${g.niveau} · $effectif étudiant(s)", style = MaterialTheme.typography.bodySmall)
                    }
                    IconButton(onClick = { aSupprimer = g }) { Icon(Icons.Default.Delete, "Supprimer") }
                }
            }
        }
    }
    if (ajout || edition != null) {
        DialogueGroupe(
            initial = edition ?: Groupe(),
            onValider = { vm.enregistrerGroupe(it); edition = null; fermerAjout() },
            onAnnuler = { edition = null; fermerAjout() }
        )
    }
    aSupprimer?.let { g ->
        DialogueConfirmation(
            "Supprimer le groupe", "Supprimer ${g.nom} ? Les étudiants resteront sans groupe.",
            onConfirmer = { vm.supprimerGroupe(g); aSupprimer = null },
            onAnnuler = { aSupprimer = null }, libelleConfirmer = "Supprimer"
        )
    }
}

@Composable
private fun DialogueGroupe(initial: Groupe, onValider: (Groupe) -> Unit, onAnnuler: () -> Unit) {
    var nom by remember { mutableStateOf(initial.nom) }
    var filiere by remember { mutableStateOf(initial.filiere) }
    var niveau by remember { mutableStateOf(initial.niveau) }
    AlertDialog(
        onDismissRequest = onAnnuler,
        title = { Text(if (initial.id.isBlank()) "Nouveau groupe" else "Modifier le groupe") },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedTextField(nom, { nom = it }, label = { Text("Nom (ex. GI-2A)") }, singleLine = true)
                OutlinedTextField(filiere, { filiere = it }, label = { Text("Filière") }, singleLine = true)
                OutlinedTextField(niveau, { niveau = it }, label = { Text("Niveau") }, singleLine = true)
            }
        },
        confirmButton = {
            TextButton(enabled = nom.isNotBlank(), onClick = {
                onValider(initial.copy(nom = nom.trim(), filiere = filiere.trim(), niveau = niveau.trim()))
            }) { Text("Enregistrer") }
        },
        dismissButton = { TextButton(onClick = onAnnuler) { Text("Annuler") } }
    )
}

// ============================================================ Matières + affectation (A-03, A-04)

@Composable
private fun OngletMatieres(vm: AdminViewModel, ajout: Boolean, fermerAjout: () -> Unit) {
    val matieres by vm.matieres.collectAsState()
    val groupes by vm.groupes.collectAsState()
    val comptes by vm.comptes.collectAsState()
    val profs = comptes.filter { it.role == Role.PROF }
    var edition by remember { mutableStateOf<Matiere?>(null) }
    var aSupprimer by remember { mutableStateOf<Matiere?>(null) }
    val nomsProfs = profs.associate { it.id to it.nomComplet }
    val nomsGroupes = groupes.associate { it.id to it.nom }

    if (matieres.isEmpty()) EtatVide("Aucune matière. Appuyez sur + pour en créer une.")
    LazyColumn(contentPadding = PaddingValues(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        items(matieres, key = { it.id }) { m ->
            Card(Modifier.fillMaxWidth().clickable { edition = m }) {
                Row(Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text(m.nom, fontWeight = FontWeight.SemiBold)
                        Text("Prof : ${m.profId?.let { nomsProfs[it] } ?: "non affecté"}", style = MaterialTheme.typography.bodySmall)
                        Text(
                            "Groupes : ${m.groupeIds.mapNotNull { nomsGroupes[it] }.joinToString().ifBlank { "aucun" }}",
                            style = MaterialTheme.typography.bodySmall
                        )
                    }
                    IconButton(onClick = { aSupprimer = m }) { Icon(Icons.Default.Delete, "Supprimer") }
                }
            }
        }
    }
    if (ajout || edition != null) {
        DialogueMatiere(
            initial = edition ?: Matiere(),
            profs = profs,
            groupes = groupes,
            onValider = { vm.enregistrerMatiere(it); edition = null; fermerAjout() },
            onAnnuler = { edition = null; fermerAjout() }
        )
    }
    aSupprimer?.let { m ->
        DialogueConfirmation(
            "Supprimer la matière", "Supprimer ${m.nom} ?",
            onConfirmer = { vm.supprimerMatiere(m); aSupprimer = null },
            onAnnuler = { aSupprimer = null }, libelleConfirmer = "Supprimer"
        )
    }
}

@Composable
private fun DialogueMatiere(
    initial: Matiere,
    profs: List<User>,
    groupes: List<Groupe>,
    onValider: (Matiere) -> Unit,
    onAnnuler: () -> Unit
) {
    var nom by remember { mutableStateOf(initial.nom) }
    var prof by remember { mutableStateOf(profs.firstOrNull { it.id == initial.profId }) }
    var groupeIds by remember { mutableStateOf(initial.groupeIds.toSet()) }
    AlertDialog(
        onDismissRequest = onAnnuler,
        title = { Text(if (initial.id.isBlank()) "Nouvelle matière" else "Modifier la matière") },
        text = {
            Column(Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedTextField(nom, { nom = it }, label = { Text("Nom") }, singleLine = true)
                ChampListe("Professeur", profs, prof, { it.nomComplet }, { prof = it })
                Text("Groupes concernés", fontWeight = FontWeight.Medium)
                groupes.forEach { g ->
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier.fillMaxWidth().clickable {
                            groupeIds = if (g.id in groupeIds) groupeIds - g.id else groupeIds + g.id
                        }
                    ) {
                        Checkbox(checked = g.id in groupeIds, onCheckedChange = null)
                        Spacer(Modifier.width(8.dp))
                        Text(g.nom)
                    }
                }
            }
        },
        confirmButton = {
            TextButton(enabled = nom.isNotBlank(), onClick = {
                onValider(initial.copy(nom = nom.trim(), profId = prof?.id, groupeIds = groupeIds.toList()))
            }) { Text("Enregistrer") }
        },
        dismissButton = { TextButton(onClick = onAnnuler) { Text("Annuler") } }
    )
}

// ============================================================ Séances

@Composable
private fun OngletSeances(vm: AdminViewModel, ajout: Boolean, fermerAjout: () -> Unit) {
    val seances by vm.seances.collectAsState()
    val matieres by vm.matieres.collectAsState()
    val groupes by vm.groupes.collectAsState()
    var aSupprimer by remember { mutableStateOf<Seance?>(null) }

    if (seances.isEmpty()) EtatVide("Aucune séance. Appuyez sur + pour planifier une séance.")
    LazyColumn(contentPadding = PaddingValues(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        items(seances, key = { it.id }) { s ->
            Card(Modifier.fillMaxWidth()) {
                Row(Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text("${s.matiereNom} · ${s.groupeNom}", fontWeight = FontWeight.SemiBold)
                        Text("${formaterDate(s.date)}, ${s.heureDebut} – ${s.heureFin}", style = MaterialTheme.typography.bodySmall)
                    }
                    if (s.appelFait) Pastille("Appel fait", VertClair, Vert)
                    IconButton(onClick = { aSupprimer = s }) { Icon(Icons.Default.Delete, "Supprimer") }
                }
            }
        }
    }
    if (ajout) {
        DialogueSeance(
            matieres = matieres,
            groupes = groupes,
            onValider = { s, n -> vm.creerSeances(s, n); fermerAjout() },
            onAnnuler = fermerAjout
        )
    }
    aSupprimer?.let { s ->
        DialogueConfirmation(
            "Supprimer la séance", "Supprimer la séance de ${s.matiereNom} du ${formaterDate(s.date)} ?",
            onConfirmer = { vm.supprimerSeance(s); aSupprimer = null },
            onAnnuler = { aSupprimer = null }, libelleConfirmer = "Supprimer"
        )
    }
}

@Composable
private fun DialogueSeance(
    matieres: List<Matiere>,
    groupes: List<Groupe>,
    onValider: (Seance, Int) -> Unit,
    onAnnuler: () -> Unit
) {
    var matiere by remember { mutableStateOf<Matiere?>(null) }
    var groupe by remember { mutableStateOf<Groupe?>(null) }
    var date by remember { mutableStateOf(aujourdhui()) }
    var debut by remember { mutableStateOf("08:30") }
    var fin by remember { mutableStateOf("10:30") }
    var semaines by remember { mutableIntStateOf(1) }
    var erreur by remember { mutableStateOf<String?>(null) }
    val groupesMatiere = groupes.filter { matiere?.groupeIds?.contains(it.id) == true }

    AlertDialog(
        onDismissRequest = onAnnuler,
        title = { Text("Nouvelle séance") },
        text = {
            Column(Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                ChampListe("Matière", matieres, matiere, { it.nom }, { matiere = it; groupe = null })
                ChampListe("Groupe", groupesMatiere, groupe, { it.nom }, { groupe = it })
                OutlinedTextField(date, { date = it }, label = { Text("Date (AAAA-MM-JJ)") }, singleLine = true)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedTextField(debut, { debut = it }, label = { Text("Début") }, singleLine = true, modifier = Modifier.weight(1f))
                    OutlinedTextField(fin, { fin = it }, label = { Text("Fin") }, singleLine = true, modifier = Modifier.weight(1f))
                }
                OutlinedTextField(
                    semaines.toString(),
                    { semaines = it.toIntOrNull() ?: 1 },
                    label = { Text("Répéter sur N semaines") },
                    singleLine = true
                )
                MessageErreur(erreur)
            }
        },
        confirmButton = {
            TextButton(onClick = {
                val m = matiere
                val g = groupe
                erreur = when {
                    m == null || g == null -> "Choisissez une matière et un groupe."
                    m.profId == null -> "Cette matière n'a pas de professeur affecté."
                    runCatching { LocalDate.parse(date) }.isFailure -> "Date invalide (format AAAA-MM-JJ)."
                    runCatching { LocalTime.parse(debut); LocalTime.parse(fin) }.isFailure -> "Heures invalides (format HH:MM)."
                    else -> null
                }
                if (erreur == null && m != null && g != null) {
                    onValider(
                        Seance(
                            matiereId = m.id, groupeId = g.id, profId = m.profId.orEmpty(),
                            date = date, heureDebut = debut, heureFin = fin,
                            matiereNom = m.nom, groupeNom = g.nom
                        ),
                        semaines
                    )
                }
            }) { Text("Créer") }
        },
        dismissButton = { TextButton(onClick = onAnnuler) { Text("Annuler") } }
    )
}

// ============================================================ Statistiques (A-06)

@Composable
private fun OngletStats(vm: AdminViewModel) {
    val absences by vm.absences.collectAsState()
    val groupes by vm.groupes.collectAsState()
    val seances by vm.seances.collectAsState()
    val s = vm.calculerStats(absences, groupes, seances)

    Column(Modifier.verticalScroll(rememberScrollState()).padding(16.dp)) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            CarteChiffre("Absences", s.total.toString(), Modifier.weight(1f))
            CarteChiffre("Justifiées", s.justifiees.toString(), Modifier.weight(1f))
            CarteChiffre("Saisies IA", s.parIa.toString(), Modifier.weight(1f))
        }
        Spacer(Modifier.height(8.dp))
        CarteChiffre("Appels faits", "${s.seancesFaites} / ${s.seancesTotal} séances", Modifier.fillMaxWidth())

        TitreSection("Par groupe")
        Barres(s.parGroupe)
        TitreSection("Par matière")
        Barres(s.parMatiere)
        TitreSection("Étudiants les plus absents")
        Barres(s.topEtudiants)
    }
}

@Composable
private fun CarteChiffre(libelle: String, valeur: String, modifier: Modifier) {
    Card(modifier, colors = CardDefaults.cardColors(containerColor = BleuClair)) {
        Column(Modifier.padding(12.dp)) {
            Text(valeur, style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold, color = Bleu)
            Text(libelle, style = MaterialTheme.typography.bodySmall)
        }
    }
}

@Composable
private fun Barres(donnees: List<Pair<String, Int>>) {
    if (donnees.isEmpty()) {
        Text("Pas encore de données.", color = MaterialTheme.colorScheme.secondary)
        return
    }
    val max = donnees.maxOf { it.second }.coerceAtLeast(1)
    donnees.forEach { (nom, n) ->
        Column(Modifier.padding(vertical = 4.dp)) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                Text(nom)
                Text(n.toString(), fontWeight = FontWeight.SemiBold)
            }
            LinearProgressIndicator(progress = { n.toFloat() / max }, modifier = Modifier.fillMaxWidth().height(6.dp))
        }
    }
}
