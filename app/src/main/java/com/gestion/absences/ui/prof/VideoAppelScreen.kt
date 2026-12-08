package com.gestion.absences.ui.prof

import androidx.camera.core.CameraSelector
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.video.FallbackStrategy
import androidx.camera.video.FileOutputOptions
import androidx.camera.video.Quality
import androidx.camera.video.QualitySelector
import androidx.camera.video.Recorder
import androidx.camera.video.Recording
import androidx.camera.video.VideoCapture
import androidx.camera.video.VideoRecordEvent
import androidx.camera.view.PreviewView
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import com.gestion.absences.ServiceLocator
import com.gestion.absences.data.model.Seance
import com.gestion.absences.data.model.User
import com.gestion.absences.ia.ApercuCamera
import com.gestion.absences.ia.AvecPermissionCamera
import com.gestion.absences.ia.ParametresIA
import com.gestion.absences.ia.cameraProvider
import com.gestion.absences.ui.common.BarreHaut
import com.gestion.absences.ui.common.messageErreur
import com.gestion.absences.ui.theme.Rouge
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import java.io.File

/**
 * Appel par vidéo (P-03) : le professeur filme la classe pendant 10 secondes
 * en balayant lentement la salle, puis la vidéo est analysée sur le téléphone.
 * La vidéo est supprimée dès la fin de l'analyse (confidentialité).
 */
class VideoAppelViewModel(private val seanceId: String) : ViewModel() {

    enum class Etat { PREPARATION, PRET, ENREGISTREMENT, ANALYSE, ERREUR }

    var etat by mutableStateOf(Etat.PREPARATION)
        private set
    var erreur by mutableStateOf<String?>(null)
        private set
    var progression by mutableStateOf(0f)
        private set
    var seance by mutableStateOf<Seance?>(null)
        private set
    var etudiants by mutableStateOf<List<User>>(emptyList())
        private set
    private var galerie: Map<String, List<FloatArray>> = emptyMap()
    val nbVisagesEnregistres get() = galerie.size

    init {
        viewModelScope.launch {
            runCatching {
                ServiceLocator.faceEngine.verifierModele()?.let { throw IllegalStateException(it) }
                val s = ServiceLocator.seanceRepository.recuperer(seanceId) ?: throw IllegalStateException("Séance introuvable")
                seance = s
                etudiants = ServiceLocator.userRepository.etudiantsDuGroupe(s.groupeId)
                // On ne compare qu'aux étudiants du groupe de la séance (moins d'erreurs, plus rapide).
                galerie = ServiceLocator.faceRepository.chargerPourEtudiants(etudiants.map { it.id })
            }
                .onSuccess { etat = Etat.PRET }
                .onFailure { echec(messageErreur(it)) }
        }
    }

    fun enregistrementDemarre() {
        etat = Etat.ENREGISTREMENT
    }

    fun echec(message: String) {
        erreur = message
        etat = Etat.ERREUR
    }

    fun recommencer() {
        erreur = null
        etat = Etat.PRET
    }

    fun analyser(video: File, onTermine: () -> Unit) {
        etat = Etat.ANALYSE
        progression = 0f
        viewModelScope.launch {
            try {
                val resultat = ServiceLocator.faceEngine.analyserVideo(
                    video = video,
                    seanceId = seanceId,
                    etudiantIds = etudiants.map { it.id },
                    galerie = galerie
                ) { progression = it }
                ServiceLocator.resultatAppelEnAttente.value = resultat
                onTermine()
            } catch (e: Exception) {
                echec("Analyse impossible : ${messageErreur(e)}")
            } finally {
                video.delete() // la vidéo de classe n'est jamais conservée
            }
        }
    }
}

@Composable
fun VideoAppelScreen(
    seanceId: String,
    onResultatPret: () -> Unit,
    onRetour: () -> Unit
) {
    val vm: VideoAppelViewModel = viewModel(key = "video-$seanceId") { VideoAppelViewModel(seanceId) }
    Scaffold(topBar = { BarreHaut("Appel par vidéo", onRetour = onRetour) }) { padding ->
        Box(Modifier.padding(padding).fillMaxSize()) {
            AvecPermissionCamera {
                ContenuVideo(vm, onResultatPret)
            }
        }
    }
}

@Composable
private fun ContenuVideo(vm: VideoAppelViewModel, onResultatPret: () -> Unit) {
    val context = LocalContext.current
    val lifecycleOwner = LocalLifecycleOwner.current
    val previewView = remember { PreviewView(context) }
    val videoCapture = remember {
        VideoCapture.withOutput(
            Recorder.Builder()
                .setQualitySelector(
                    QualitySelector.from(Quality.HD, FallbackStrategy.lowerQualityOrHigherThan(Quality.SD))
                )
                .build()
        )
    }
    var enregistrement by remember { mutableStateOf<Recording?>(null) }
    var provider by remember { mutableStateOf<ProcessCameraProvider?>(null) }
    var secondes by remember { mutableIntStateOf(ParametresIA.DUREE_VIDEO_SECONDES) }

    // Branche la caméra arrière sur l'aperçu et l'enregistreur vidéo.
    LaunchedEffect(Unit) {
        runCatching {
            val p = context.cameraProvider()
            p.unbindAll()
            val preview = Preview.Builder().build().also { it.setSurfaceProvider(previewView.surfaceProvider) }
            p.bindToLifecycle(lifecycleOwner, CameraSelector.DEFAULT_BACK_CAMERA, preview, videoCapture)
            provider = p
        }.onFailure { vm.echec("Caméra indisponible : ${it.message}") }
    }
    DisposableEffect(Unit) {
        onDispose {
            enregistrement?.stop()
            provider?.unbindAll()
        }
    }

    // Compte à rebours de 10 s puis arrêt automatique.
    LaunchedEffect(vm.etat) {
        if (vm.etat == VideoAppelViewModel.Etat.ENREGISTREMENT) {
            for (s in ParametresIA.DUREE_VIDEO_SECONDES downTo 1) {
                secondes = s
                delay(1_000)
            }
            enregistrement?.stop()
            enregistrement = null
        }
    }

    fun demarrer() {
        val fichier = File(context.cacheDir, "appel_${System.currentTimeMillis()}.mp4")
        enregistrement = videoCapture.output
            .prepareRecording(context, FileOutputOptions.Builder(fichier).build())
            .start(ContextCompat.getMainExecutor(context)) { evenement ->
                if (evenement is VideoRecordEvent.Finalize) {
                    if (fichier.exists() && fichier.length() > 0 &&
                        (!evenement.hasError() || evenement.error == VideoRecordEvent.Finalize.ERROR_DURATION_LIMIT_REACHED)
                    ) {
                        vm.analyser(fichier, onResultatPret)
                    } else {
                        fichier.delete()
                        vm.echec("L'enregistrement a échoué (code ${evenement.error}). Réessayez.")
                    }
                }
            }
        vm.enregistrementDemarre()
    }

    Column(Modifier.fillMaxSize()) {
        Box(Modifier.weight(1f).fillMaxWidth()) {
            ApercuCamera(previewView, Modifier.fillMaxSize())
            if (vm.etat == VideoAppelViewModel.Etat.ENREGISTREMENT) {
                Text(
                    "● $secondes s",
                    color = Color.White,
                    fontSize = 22.sp,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier
                        .align(Alignment.TopCenter)
                        .padding(16.dp)
                        .background(Rouge, CircleShape)
                        .padding(horizontal = 16.dp, vertical = 6.dp)
                )
            }
            if (vm.etat == VideoAppelViewModel.Etat.ANALYSE) {
                Column(
                    Modifier.fillMaxSize().background(Color(0xCC000000)).padding(32.dp),
                    verticalArrangement = Arrangement.Center,
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    CircularProgressIndicator(color = Color.White)
                    Text("Analyse des visages… ${(vm.progression * 100).toInt()} %", color = Color.White, modifier = Modifier.padding(top = 16.dp))
                    LinearProgressIndicator(progress = { vm.progression }, modifier = Modifier.fillMaxWidth().padding(top = 8.dp))
                    Text("Tout est calculé sur le téléphone.", color = Color.White.copy(alpha = 0.7f), fontSize = 12.sp)
                }
            }
        }

        Column(Modifier.fillMaxWidth().padding(16.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            when (vm.etat) {
                VideoAppelViewModel.Etat.PREPARATION -> {
                    CircularProgressIndicator(Modifier.size(28.dp))
                    Text("Chargement des visages du groupe…")
                }
                VideoAppelViewModel.Etat.PRET -> {
                    val s = vm.seance
                    Text("${s?.matiereNom} · ${s?.groupeNom}", fontWeight = FontWeight.SemiBold)
                    Text(
                        "${vm.nbVisagesEnregistres} / ${vm.etudiants.size} étudiants ont un visage enregistré.",
                        style = MaterialTheme.typography.bodySmall
                    )
                    if (vm.nbVisagesEnregistres == 0) Text(
                        "Aucun visage enregistré : tous les étudiants seront « non reconnus ». Demandez à l'administrateur d'enregistrer les visages.",
                        color = Rouge, textAlign = TextAlign.Center, style = MaterialTheme.typography.bodySmall
                    )
                    Text(
                        "Balayez lentement la salle pendant ${ParametresIA.DUREE_VIDEO_SECONDES} secondes.",
                        textAlign = TextAlign.Center, modifier = Modifier.padding(vertical = 8.dp)
                    )
                    Button(
                        onClick = { demarrer() },
                        colors = ButtonDefaults.buttonColors(containerColor = Rouge),
                        modifier = Modifier.fillMaxWidth().height(56.dp)
                    ) { Text("Filmer la classe") }
                }
                VideoAppelViewModel.Etat.ENREGISTREMENT -> Text("Enregistrement… balayez lentement la salle.")
                VideoAppelViewModel.Etat.ANALYSE -> Text("Veuillez patienter.")
                VideoAppelViewModel.Etat.ERREUR -> {
                    Text(vm.erreur.orEmpty(), color = MaterialTheme.colorScheme.error, textAlign = TextAlign.Center)
                    if (vm.seance != null) Button(onClick = vm::recommencer, modifier = Modifier.padding(top = 8.dp)) { Text("Réessayer") }
                }
            }
        }
    }
}
