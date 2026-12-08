package com.gestion.absences

import android.Manifest
import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import com.gestion.absences.ui.navigation.AppNavigation
import com.gestion.absences.ui.theme.AbsencesTheme

class MainActivity : ComponentActivity() {

    private val demandeNotifications =
        registerForActivityResult(ActivityResultContracts.RequestPermission()) { /* rien à faire */ }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Android 13+ : la permission de notification doit être demandée explicitement (E-02).
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            demandeNotifications.launch(Manifest.permission.POST_NOTIFICATIONS)
        }

        setContent {
            AbsencesTheme {
                AppNavigation()
            }
        }
    }
}
