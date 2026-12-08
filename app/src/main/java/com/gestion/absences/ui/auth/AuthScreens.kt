package com.gestion.absences.ui.auth

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.unit.dp
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import com.gestion.absences.ServiceLocator
import com.gestion.absences.data.model.User
import com.gestion.absences.ui.common.BarreHaut
import com.gestion.absences.ui.common.MessageErreur
import com.gestion.absences.ui.common.messageErreur
import kotlinx.coroutines.launch

// ---------------------------------------------------------------- Connexion (C-01, C-02)

class LoginViewModel : ViewModel() {
    var email by mutableStateOf("")
    var motDePasse by mutableStateOf("")
    var chargement by mutableStateOf(false)
        private set
    var erreur by mutableStateOf<String?>(null)
        private set
    var info by mutableStateOf<String?>(null)
        private set

    fun connecter(onSucces: (User) -> Unit) {
        if (email.isBlank() || motDePasse.isBlank()) {
            erreur = "Saisissez votre email et votre mot de passe."
            return
        }
        chargement = true
        erreur = null
        viewModelScope.launch {
            runCatching { ServiceLocator.authRepository.login(email, motDePasse) }
                .onSuccess { user ->
                    ServiceLocator.ouvrirSession(user)
                    onSucces(user)
                }
                .onFailure { erreur = messageErreur(it) }
            chargement = false
        }
    }

    fun motDePasseOublie() {
        if (email.isBlank()) {
            erreur = "Saisissez d'abord votre email."
            return
        }
        viewModelScope.launch {
            runCatching { ServiceLocator.authRepository.envoyerEmailReinitialisation(email) }
                .onSuccess { info = "Un email de réinitialisation a été envoyé."; erreur = null }
                .onFailure { erreur = messageErreur(it) }
        }
    }
}

@Composable
fun LoginScreen(onConnecte: (User) -> Unit, vm: LoginViewModel = viewModel()) {
    Scaffold { padding ->
        Column(
            Modifier.fillMaxSize().padding(padding).padding(28.dp),
            verticalArrangement = Arrangement.Center,
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Icon(
                Icons.Default.CheckCircle, null,
                tint = MaterialTheme.colorScheme.primary,
                modifier = Modifier.size(64.dp)
            )
            Spacer(Modifier.height(12.dp))
            Text("Gestion des absences", style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Bold)
            Text("Connectez-vous pour continuer", color = MaterialTheme.colorScheme.secondary)
            Spacer(Modifier.height(28.dp))

            OutlinedTextField(
                value = vm.email,
                onValueChange = { vm.email = it },
                label = { Text("Email") },
                singleLine = true,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email),
                modifier = Modifier.fillMaxWidth()
            )
            Spacer(Modifier.height(12.dp))
            OutlinedTextField(
                value = vm.motDePasse,
                onValueChange = { vm.motDePasse = it },
                label = { Text("Mot de passe") },
                singleLine = true,
                visualTransformation = PasswordVisualTransformation(),
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password),
                modifier = Modifier.fillMaxWidth()
            )
            MessageErreur(vm.erreur)
            vm.info?.let { Text(it, color = MaterialTheme.colorScheme.primary) }
            Spacer(Modifier.height(16.dp))
            Button(
                onClick = { vm.connecter(onConnecte) },
                enabled = !vm.chargement,
                modifier = Modifier.fillMaxWidth().height(50.dp)
            ) {
                if (vm.chargement) CircularProgressIndicator(Modifier.size(22.dp), strokeWidth = 2.dp)
                else Text("Se connecter")
            }
            TextButton(onClick = vm::motDePasseOublie) { Text("Mot de passe oublié ?") }
        }
    }
}

// ---------------------------------------------------------------- Changer le mot de passe (C-03)

@Composable
fun ChangerMotDePasseScreen(onRetour: () -> Unit) {
    var ancien by remember { mutableStateOf("") }
    var nouveau by remember { mutableStateOf("") }
    var confirmation by remember { mutableStateOf("") }
    var erreur by remember { mutableStateOf<String?>(null) }
    var succes by remember { mutableStateOf(false) }
    var chargement by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()

    Scaffold(topBar = { BarreHaut("Mot de passe", onRetour = onRetour) }) { padding ->
        Column(Modifier.padding(padding).padding(20.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            OutlinedTextField(
                ancien, { ancien = it }, label = { Text("Mot de passe actuel") },
                visualTransformation = PasswordVisualTransformation(), singleLine = true,
                modifier = Modifier.fillMaxWidth()
            )
            OutlinedTextField(
                nouveau, { nouveau = it }, label = { Text("Nouveau mot de passe") },
                visualTransformation = PasswordVisualTransformation(), singleLine = true,
                modifier = Modifier.fillMaxWidth()
            )
            OutlinedTextField(
                confirmation, { confirmation = it }, label = { Text("Confirmer le nouveau mot de passe") },
                visualTransformation = PasswordVisualTransformation(), singleLine = true,
                modifier = Modifier.fillMaxWidth()
            )
            MessageErreur(erreur)
            if (succes) Text("Mot de passe modifié.", color = MaterialTheme.colorScheme.primary)
            Button(
                enabled = !chargement,
                onClick = {
                    erreur = null
                    when {
                        nouveau.length < 6 -> erreur = "Au moins 6 caractères."
                        nouveau != confirmation -> erreur = "Les deux mots de passe ne correspondent pas."
                        else -> scope.launch {
                            chargement = true
                            runCatching { ServiceLocator.authRepository.changerMotDePasse(ancien, nouveau) }
                                .onSuccess { succes = true; ancien = ""; nouveau = ""; confirmation = "" }
                                .onFailure { erreur = messageErreur(it) }
                            chargement = false
                        }
                    }
                },
                modifier = Modifier.fillMaxWidth().height(50.dp)
            ) { Text("Enregistrer") }
        }
    }
}
