package com.gestion.absences.ui.common

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.ExitToApp
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.MoreVert
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ExposedDropdownMenuBox
import androidx.compose.material3.ExposedDropdownMenuDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.util.Locale

/** Barre du haut commune : titre, retour éventuel, menu mot de passe / déconnexion (C-03). */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun BarreHaut(
    titre: String,
    onRetour: (() -> Unit)? = null,
    onMotDePasse: (() -> Unit)? = null,
    onDeconnexion: (() -> Unit)? = null
) {
    var menu by remember { mutableStateOf(false) }
    TopAppBar(
        title = { Text(titre, fontWeight = FontWeight.SemiBold) },
        navigationIcon = {
            if (onRetour != null) {
                IconButton(onClick = onRetour) {
                    Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Retour")
                }
            }
        },
        actions = {
            if (onMotDePasse != null || onDeconnexion != null) {
                IconButton(onClick = { menu = true }) {
                    Icon(Icons.Default.MoreVert, contentDescription = "Menu")
                }
                DropdownMenu(expanded = menu, onDismissRequest = { menu = false }) {
                    if (onMotDePasse != null) DropdownMenuItem(
                        text = { Text("Changer le mot de passe") },
                        leadingIcon = { Icon(Icons.Default.Lock, null) },
                        onClick = { menu = false; onMotDePasse() }
                    )
                    if (onDeconnexion != null) DropdownMenuItem(
                        text = { Text("Se déconnecter") },
                        leadingIcon = { Icon(Icons.AutoMirrored.Filled.ExitToApp, null) },
                        onClick = { menu = false; onDeconnexion() }
                    )
                }
            }
        },
        colors = TopAppBarDefaults.topAppBarColors(
            containerColor = MaterialTheme.colorScheme.primary,
            titleContentColor = Color.White,
            navigationIconContentColor = Color.White,
            actionIconContentColor = Color.White
        )
    )
}

@Composable
fun Chargement(modifier: Modifier = Modifier) {
    Box(modifier.fillMaxSize(), contentAlignment = Alignment.Center) { CircularProgressIndicator() }
}

@Composable
fun EtatVide(texte: String, modifier: Modifier = Modifier) {
    Box(modifier.fillMaxSize().padding(32.dp), contentAlignment = Alignment.Center) {
        Text(texte, color = MaterialTheme.colorScheme.secondary, textAlign = TextAlign.Center)
    }
}

@Composable
fun MessageErreur(texte: String?) {
    if (!texte.isNullOrBlank()) {
        Text(
            texte,
            color = MaterialTheme.colorScheme.error,
            style = MaterialTheme.typography.bodyMedium,
            modifier = Modifier.padding(vertical = 4.dp)
        )
    }
}

/** Petite pastille colorée (statut d'absence ou de réclamation). */
@Composable
fun Pastille(texte: String, fond: Color, couleur: Color) {
    Text(
        texte,
        color = couleur,
        fontSize = 12.sp,
        fontWeight = FontWeight.SemiBold,
        modifier = Modifier
            .background(fond, RoundedCornerShape(50))
            .padding(horizontal = 10.dp, vertical = 3.dp)
    )
}

@Composable
fun DialogueConfirmation(
    titre: String,
    texte: String,
    onConfirmer: () -> Unit,
    onAnnuler: () -> Unit,
    libelleConfirmer: String = "Confirmer"
) {
    AlertDialog(
        onDismissRequest = onAnnuler,
        title = { Text(titre) },
        text = { Text(texte) },
        confirmButton = { TextButton(onClick = onConfirmer) { Text(libelleConfirmer) } },
        dismissButton = { TextButton(onClick = onAnnuler) { Text("Annuler") } }
    )
}

/** Liste déroulante générique (choix d'un groupe, d'un professeur, d'une absence…). */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun <T> ChampListe(
    libelle: String,
    options: List<T>,
    selection: T?,
    texteOption: (T) -> String,
    onSelection: (T) -> Unit,
    modifier: Modifier = Modifier,
    texteVide: String = "Choisir…"
) {
    var ouvert by remember { mutableStateOf(false) }
    ExposedDropdownMenuBox(expanded = ouvert, onExpandedChange = { ouvert = it }, modifier = modifier) {
        OutlinedTextField(
            value = selection?.let(texteOption) ?: texteVide,
            onValueChange = {},
            readOnly = true,
            label = { Text(libelle) },
            trailingIcon = { ExposedDropdownMenuDefaults.TrailingIcon(expanded = ouvert) },
            modifier = Modifier.menuAnchor().fillMaxWidth()
        )
        ExposedDropdownMenu(expanded = ouvert, onDismissRequest = { ouvert = false }) {
            options.forEach { option ->
                DropdownMenuItem(
                    text = { Text(texteOption(option)) },
                    onClick = { onSelection(option); ouvert = false }
                )
            }
        }
    }
}

@Composable
fun LigneInfo(libelle: String, valeur: String) {
    Row(Modifier.fillMaxWidth().padding(vertical = 2.dp), horizontalArrangement = Arrangement.SpaceBetween) {
        Text(libelle, color = MaterialTheme.colorScheme.secondary)
        Text(valeur, fontWeight = FontWeight.Medium)
    }
}

@Composable
fun TitreSection(texte: String) {
    Column(Modifier.padding(top = 12.dp, bottom = 4.dp)) {
        Text(texte, style = MaterialTheme.typography.titleSmall, color = MaterialTheme.colorScheme.primary)
    }
}

/** "2026-12-01" -> "lun. 1 déc." */
fun formaterDate(iso: String): String = runCatching {
    LocalDate.parse(iso).format(DateTimeFormatter.ofPattern("EEE d MMM", Locale.FRENCH))
}.getOrDefault(iso)

fun aujourdhui(): String = LocalDate.now().toString()

/** Traduit les erreurs Firebase courantes en messages lisibles. */
fun messageErreur(e: Throwable): String {
    val m = e.message.orEmpty()
    return when {
        "password is invalid" in m || "INVALID_LOGIN_CREDENTIALS" in m || "credential is incorrect" in m ->
            "Email ou mot de passe incorrect."
        "no user record" in m -> "Aucun compte avec cet email."
        "badly formatted" in m -> "Adresse email invalide."
        "email address is already in use" in m -> "Cet email est déjà utilisé."
        "at least 6 characters" in m || "WEAK_PASSWORD" in m -> "Le mot de passe doit faire au moins 6 caractères."
        "network" in m.lowercase() -> "Pas de connexion internet."
        "PERMISSION_DENIED" in m -> "Action non autorisée pour votre rôle."
        else -> m.ifBlank { "Une erreur est survenue." }
    }
}
