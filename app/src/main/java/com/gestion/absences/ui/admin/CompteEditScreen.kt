package com.gestion.absences.ui.admin

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Face
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.unit.dp
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import com.gestion.absences.ServiceLocator
import com.gestion.absences.data.model.Groupe
import com.gestion.absences.data.model.Role
import com.gestion.absences.data.model.User
import com.gestion.absences.ui.common.BarreHaut
import com.gestion.absences.ui.common.Chargement
import com.gestion.absences.ui.common.ChampListe
import com.gestion.absences.ui.common.MessageErreur
import com.gestion.absences.ui.common.messageErreur
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch

/** Création / modification d'un compte professeur ou étudiant (A-01). */
class CompteEditViewModel(private val userId: String?) : ViewModel() {

    val creation = userId == null
    var chargement by mutableStateOf(!creation)
        private set
    var enregistrement by mutableStateOf(false)
        private set
    var erreur by mutableStateOf<String?>(null)

    var nom by mutableStateOf("")
    var prenom by mutableStateOf("")
    var email by mutableStateOf("")
    var motDePasse by mutableStateOf("")
    var role by mutableStateOf(Role.ETUDIANT)
    var groupeId by mutableStateOf<String?>(null)

    val groupes = ServiceLocator.referentielRepository.observerGroupes()
        .catch { emit(emptyList()) }
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), emptyList())

    init {
        if (userId != null) viewModelScope.launch {
            runCatching { ServiceLocator.userRepository.recuperer(userId) }
                .onSuccess { u ->
                    if (u != null) {
                        nom = u.nom; prenom = u.prenom; email = u.email; role = u.role; groupeId = u.groupeId
                    }
                }
                .onFailure { erreur = messageErreur(it) }
            chargement = false
        }
    }

    fun enregistrer(onTermine: () -> Unit) {
        erreur = when {
            nom.isBlank() || prenom.isBlank() -> "Le nom et le prénom sont obligatoires."
            creation && !android.util.Patterns.EMAIL_ADDRESS.matcher(email.trim()).matches() -> "Email invalide."
            creation && motDePasse.length < 6 -> "Mot de passe provisoire : au moins 6 caractères."
            role == Role.ETUDIANT && groupeId == null -> "Choisissez le groupe de l'étudiant."
            else -> null
        }
        if (erreur != null) return
        enregistrement = true
        val user = User(
            id = userId.orEmpty(),
            nom = nom.trim(),
            prenom = prenom.trim(),
            email = email.trim(),
            role = role,
            groupeId = if (role == Role.ETUDIANT) groupeId else null
        )
        viewModelScope.launch {
            runCatching {
                if (creation) ServiceLocator.userRepository.creer(user, motDePasse)
                else ServiceLocator.userRepository.modifier(user)
            }
                .onSuccess { onTermine() }
                .onFailure { erreur = messageErreur(it) }
            enregistrement = false
        }
    }
}

@Composable
fun CompteEditScreen(
    userId: String?,
    onRetour: () -> Unit,
    onEnregistrerVisage: (String) -> Unit
) {
    val vm: CompteEditViewModel = viewModel(key = "compte-$userId") { CompteEditViewModel(userId) }
    val groupes by vm.groupes.collectAsState()

    Scaffold(topBar = { BarreHaut(if (vm.creation) "Nouveau compte" else "Modifier le compte", onRetour = onRetour) }) { padding ->
        if (vm.chargement) {
            Chargement(Modifier.padding(padding))
            return@Scaffold
        }
        Column(
            Modifier.padding(padding).padding(20.dp).verticalScroll(rememberScrollState()),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Text("Rôle")
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                listOf(Role.ETUDIANT, Role.PROF, Role.ADMIN).forEach { r ->
                    FilterChip(vm.role == r, { vm.role = r }, { Text(r.libelle()) })
                }
            }
            OutlinedTextField(vm.prenom, { vm.prenom = it }, label = { Text("Prénom") }, singleLine = true, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(vm.nom, { vm.nom = it }, label = { Text("Nom") }, singleLine = true, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(
                vm.email, { vm.email = it },
                label = { Text("Email") },
                enabled = vm.creation,
                singleLine = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email),
                modifier = Modifier.fillMaxWidth()
            )
            if (vm.creation) {
                OutlinedTextField(
                    vm.motDePasse, { vm.motDePasse = it },
                    label = { Text("Mot de passe provisoire") },
                    singleLine = true,
                    visualTransformation = PasswordVisualTransformation(),
                    modifier = Modifier.fillMaxWidth()
                )
                Text("L'utilisateur pourra le changer après sa première connexion.")
            }
            if (vm.role == Role.ETUDIANT) {
                ChampListe<Groupe>(
                    "Groupe", groupes, groupes.firstOrNull { it.id == vm.groupeId },
                    { it.nom }, { vm.groupeId = it.id },
                    modifier = Modifier.fillMaxWidth()
                )
            }
            MessageErreur(vm.erreur)
            Button(
                onClick = { vm.enregistrer(onRetour) },
                enabled = !vm.enregistrement,
                modifier = Modifier.fillMaxWidth().height(50.dp)
            ) {
                if (vm.enregistrement) CircularProgressIndicator(Modifier.size(22.dp), strokeWidth = 2.dp)
                else Text("Enregistrer")
            }
            if (!vm.creation && vm.role == Role.ETUDIANT && userId != null) {
                OutlinedButton(onClick = { onEnregistrerVisage(userId) }, modifier = Modifier.fillMaxWidth()) {
                    Icon(Icons.Default.Face, null)
                    Text("  Enregistrer le visage")
                }
            }
        }
    }
}
