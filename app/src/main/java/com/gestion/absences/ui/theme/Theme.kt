package com.gestion.absences.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

val Bleu = Color(0xFF1E4E8C)
val BleuClair = Color(0xFFE3ECF8)
val Vert = Color(0xFF2E7D32)
val VertClair = Color(0xFFE6F4E7)
val Rouge = Color(0xFFC62828)
val RougeClair = Color(0xFFFCE8E8)
val Orange = Color(0xFFE08A00)
val OrangeClair = Color(0xFFFFF3DC)

private val Couleurs = lightColorScheme(
    primary = Bleu,
    onPrimary = Color.White,
    primaryContainer = BleuClair,
    onPrimaryContainer = Color(0xFF0D2A50),
    secondary = Color(0xFF4A5C78),
    error = Rouge,
    background = Color(0xFFF7F8FA),
    surface = Color.White,
    surfaceVariant = Color(0xFFEEF1F5)
)

@Composable
fun AbsencesTheme(content: @Composable () -> Unit) {
    MaterialTheme(colorScheme = Couleurs, content = content)
}
