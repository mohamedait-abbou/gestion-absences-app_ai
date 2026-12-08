package com.gestion.absences.ui.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.rememberCoroutineScope
import androidx.navigation.NavHostController
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import com.gestion.absences.ServiceLocator
import com.gestion.absences.data.model.Role
import com.gestion.absences.ui.admin.AdminHomeScreen
import com.gestion.absences.ui.admin.CompteEditScreen
import com.gestion.absences.ui.admin.EnregistrementVisageScreen
import com.gestion.absences.ui.auth.ChangerMotDePasseScreen
import com.gestion.absences.ui.auth.LoginScreen
import com.gestion.absences.ui.common.Chargement
import com.gestion.absences.ui.etudiant.EtudiantHomeScreen
import com.gestion.absences.ui.etudiant.NouvelleReclamationScreen
import com.gestion.absences.ui.prof.AppelScreen
import com.gestion.absences.ui.prof.ProfHomeScreen
import com.gestion.absences.ui.prof.VideoAppelScreen
import kotlinx.coroutines.launch

object Routes {
    const val DEMARRAGE = "demarrage"
    const val LOGIN = "login"
    const val MOT_DE_PASSE = "motdepasse"

    const val ADMIN = "admin"
    const val ADMIN_COMPTE = "admin/compte?userId={userId}"
    const val ADMIN_VISAGE = "admin/visage/{userId}"
    fun adminCompte(userId: String?) = if (userId == null) "admin/compte" else "admin/compte?userId=$userId"
    fun adminVisage(userId: String) = "admin/visage/$userId"

    const val PROF = "prof"
    const val PROF_APPEL = "prof/appel/{seanceId}"
    const val PROF_VIDEO = "prof/video/{seanceId}"
    fun profAppel(seanceId: String) = "prof/appel/$seanceId"
    fun profVideo(seanceId: String) = "prof/video/$seanceId"

    const val ETUDIANT = "etudiant"
    const val ETUDIANT_RECLAMATION = "etudiant/reclamation?absenceId={absenceId}"
    fun etudiantReclamation(absenceId: String?) =
        if (absenceId == null) "etudiant/reclamation" else "etudiant/reclamation?absenceId=$absenceId"

    /** Redirection selon le rôle après connexion (C-02). */
    fun accueil(role: Role) = when (role) {
        Role.ADMIN -> ADMIN
        Role.PROF -> PROF
        Role.ETUDIANT -> ETUDIANT
    }
}

private fun NavHostController.allerVersAccueil(route: String) {
    navigate(route) { popUpTo(0) { inclusive = true } }
}

@Composable
fun AppNavigation() {
    val nav = rememberNavController()
    val scope = rememberCoroutineScope()

    val deconnexion: () -> Unit = {
        scope.launch {
            ServiceLocator.authRepository.logout()
            ServiceLocator.ouvrirSession(null)
            nav.allerVersAccueil(Routes.LOGIN)
        }
    }
    val motDePasse: () -> Unit = { nav.navigate(Routes.MOT_DE_PASSE) }

    NavHost(navController = nav, startDestination = Routes.DEMARRAGE) {

        // Session déjà ouverte ? On va directement dans l'espace du rôle.
        composable(Routes.DEMARRAGE) {
            Chargement()
            LaunchedEffect(Unit) {
                val profil = if (ServiceLocator.authRepository.currentUserId != null)
                    runCatching { ServiceLocator.authRepository.currentUserProfile() }.getOrNull()
                else null
                ServiceLocator.ouvrirSession(profil)
                if (profil != null) {
                    ServiceLocator.authRepository.enregistrerJetonFcm()
                    nav.allerVersAccueil(Routes.accueil(profil.role))
                } else {
                    nav.allerVersAccueil(Routes.LOGIN)
                }
            }
        }

        composable(Routes.LOGIN) {
            LoginScreen(onConnecte = { user -> nav.allerVersAccueil(Routes.accueil(user.role)) })
        }

        composable(Routes.MOT_DE_PASSE) {
            ChangerMotDePasseScreen(onRetour = { nav.popBackStack() })
        }

        // ------------------------------------------------ Administrateur
        composable(Routes.ADMIN) {
            AdminHomeScreen(
                onOuvrirCompte = { nav.navigate(Routes.adminCompte(it)) },
                onEnregistrerVisage = { nav.navigate(Routes.adminVisage(it)) },
                onMotDePasse = motDePasse,
                onDeconnexion = deconnexion
            )
        }
        composable(
            Routes.ADMIN_COMPTE,
            arguments = listOf(navArgument("userId") { type = NavType.StringType; nullable = true; defaultValue = null })
        ) { entry ->
            CompteEditScreen(
                userId = entry.arguments?.getString("userId"),
                onRetour = { nav.popBackStack() },
                onEnregistrerVisage = { nav.navigate(Routes.adminVisage(it)) }
            )
        }
        composable(Routes.ADMIN_VISAGE) { entry ->
            EnregistrementVisageScreen(
                userId = entry.arguments?.getString("userId").orEmpty(),
                onRetour = { nav.popBackStack() }
            )
        }

        // ------------------------------------------------ Professeur
        composable(Routes.PROF) {
            ProfHomeScreen(
                onFaireAppel = { nav.navigate(Routes.profAppel(it)) },
                onMotDePasse = motDePasse,
                onDeconnexion = deconnexion
            )
        }
        composable(Routes.PROF_APPEL) { entry ->
            val seanceId = entry.arguments?.getString("seanceId").orEmpty()
            AppelScreen(
                seanceId = seanceId,
                onVideo = { nav.navigate(Routes.profVideo(seanceId)) },
                onTermine = { nav.popBackStack(Routes.PROF, inclusive = false) },
                onRetour = { nav.popBackStack() }
            )
        }
        composable(Routes.PROF_VIDEO) { entry ->
            VideoAppelScreen(
                seanceId = entry.arguments?.getString("seanceId").orEmpty(),
                // le résultat est déposé dans ServiceLocator.resultatAppelEnAttente,
                // on revient sur l'écran d'appel qui le récupère.
                onResultatPret = { nav.popBackStack() },
                onRetour = { nav.popBackStack() }
            )
        }

        // ------------------------------------------------ Étudiant
        composable(Routes.ETUDIANT) {
            EtudiantHomeScreen(
                onReclamer = { nav.navigate(Routes.etudiantReclamation(it)) },
                onMotDePasse = motDePasse,
                onDeconnexion = deconnexion
            )
        }
        composable(
            Routes.ETUDIANT_RECLAMATION,
            arguments = listOf(navArgument("absenceId") { type = NavType.StringType; nullable = true; defaultValue = null })
        ) { entry ->
            NouvelleReclamationScreen(
                absenceId = entry.arguments?.getString("absenceId"),
                onRetour = { nav.popBackStack() }
            )
        }
    }
}
