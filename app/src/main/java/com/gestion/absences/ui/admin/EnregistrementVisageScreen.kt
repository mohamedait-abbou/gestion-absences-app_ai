package com.gestion.absences.ui.admin

import android.graphics.Bitmap
import android.graphics.Matrix
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageCapture
import androidx.camera.core.ImageCaptureException
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.compose.foundation.Image
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material3.Button
import androidx.compose.material3.Checkbox
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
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
import androidx.core.content.ContextCompat
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.viewModelScope
import androidx.lifecycle.viewmodel.compose.viewModel
import com.gestion.absences.ServiceLocator
import com.gestion.absences.data.model.User
import com.gestion.absences.ia.ApercuCamera
import com.gestion.absences.ia.AvecPermissionCamera
import com.gestion.absences.ia.FaceRecognitionEngine
import com.gestion.absences.ia.ParametresIA
import com.gestion.absences.ia.cameraProvider
import com.gestion.absences.ui.common.BarreHaut
import com.gestion.absences.ui.common.MessageErreur
import com.gestion.absences.ui.common.messageErreur
import kotlinx.coroutines.launch

/**
 * Enregistrement du visage d'un étudiant (A-05, phase 1 du module IA) :
 * 3 à 5 photos -> ML Kit recadre -> MobileFaceNet -> vecteurs enregistrés dans Firestore.
 * Les photos ne sont jamais enregistrées : elles restent en mémoire le temps de l'écran.
 */
class EnregistrementVisageViewModel(private val userId: String) : ViewModel() {

    data class Capture(val recadrage: Bitmap, val embeddings: List<FloatArray>)

    var etudiant by mutableStateOf<User?>(null)
        private set
    var captures by mutableStateOf<List<Capture>>(emptyList())
        private set
    var consentement by mutableStateOf(false)
    var traitement by mutableStateOf(false)
        private set
    var erreur by mutableStateOf<String?>(null)
    var termine by mutableStateOf(false)
        private set

    init {
        viewModelScope.launch {
            etudiant = runCatching { ServiceLocator.userRepository.recuperer(userId) }.getOrNull()
            ServiceLocator.faceEngine.verifierModele()?.let { erreur = it }
        }
    }

    fun analyserPhoto(photo: Bitmap) {
        traitement = true
        erreur = null
        viewModelScope.launch {
            runCatching { ServiceLocator.faceEngine.embeddingsEnregistrement(photo) }
                .onSuccess { r ->
                    when (r) {
                        is FaceRecognitionEngine.ResultatPhoto.Ok -> captures = captures + Capture(r.recadrage, r.embeddings)
                        is FaceRecognitionEngine.ResultatPhoto.Erreur -> erreur = r.message
                    }
                }
                .onFailure { erreur = messageErreur(it) }
            traitement = false
        }
    }

    fun retirer(index: Int) {
        captures = captures.filterIndexed { i, _ -> i != index }
    }

    fun enregistrer() {
        if (!consentement) {
            erreur = "L'accord de l'étudiant est obligatoire (protection des données, loi 09-08)."
            return
        }
        traitement = true
        viewModelScope.launch {
            runCatching {
                ServiceLocator.faceRepository.enregistrerEmbeddings(userId, captures.flatMap { it.embeddings })
            }
                .onSuccess { termine = true; captures = emptyList() }
                .onFailure { erreur = messageErreur(it) }
            traitement = false
        }
    }

    fun supprimerVisage() {
        viewModelScope.launch {
            runCatching { ServiceLocator.faceRepository.supprimerEmbeddings(userId) }
                .onSuccess { etudiant = etudiant?.copy(visageEnregistre = false) }
                .onFailure { erreur = messageErreur(it) }
        }
    }
}

@Composable
fun EnregistrementVisageScreen(userId: String, onRetour: () -> Unit) {
    val vm: EnregistrementVisageViewModel = viewModel(key = "visage-$userId") { EnregistrementVisageViewModel(userId) }

    LaunchedEffect(vm.termine) { if (vm.termine) onRetour() }

    Scaffold(topBar = { BarreHaut("Enregistrer le visage", onRetour = onRetour) }) { padding ->
        Box(Modifier.padding(padding).fillMaxSize()) {
            AvecPermissionCamera { ContenuEnregistrement(vm) }
        }
    }
}

@Composable
private fun ContenuEnregistrement(vm: EnregistrementVisageViewModel) {
    val context = LocalContext.current
    val lifecycleOwner = LocalLifecycleOwner.current
    val previewView = remember { PreviewView(context) }
    val imageCapture = remember {
        ImageCapture.Builder().setCaptureMode(ImageCapture.CAPTURE_MODE_MINIMIZE_LATENCY).build()
    }
    var cameraAvant by remember { mutableStateOf(false) }
    var provider by remember { mutableStateOf<ProcessCameraProvider?>(null) }

    LaunchedEffect(cameraAvant) {
        runCatching {
            val p = context.cameraProvider()
            p.unbindAll()
            val preview = Preview.Builder().build().also { it.setSurfaceProvider(previewView.surfaceProvider) }
            val selecteur = if (cameraAvant) CameraSelector.DEFAULT_FRONT_CAMERA else CameraSelector.DEFAULT_BACK_CAMERA
            p.bindToLifecycle(lifecycleOwner, selecteur, preview, imageCapture)
            provider = p
        }.onFailure { vm.erreur = "Caméra indisponible : ${it.message}" }
    }
    DisposableEffect(Unit) { onDispose { provider?.unbindAll() } }

    fun prendrePhoto() {
        imageCapture.takePicture(
            ContextCompat.getMainExecutor(context),
            object : ImageCapture.OnImageCapturedCallback() {
                override fun onCaptureSuccess(image: ImageProxy) {
                    val rotation = image.imageInfo.rotationDegrees
                    val brute = image.toBitmap()
                    image.close()
                    val photo = if (rotation == 0) brute else Bitmap.createBitmap(
                        brute, 0, 0, brute.width, brute.height,
                        Matrix().apply { postRotate(rotation.toFloat()) }, true
                    )
                    vm.analyserPhoto(photo)
                }

                override fun onError(exception: ImageCaptureException) {
                    vm.erreur = "Photo impossible : ${exception.message}"
                }
            }
        )
    }

    val nb = vm.captures.size
    Column(Modifier.fillMaxSize()) {
        Box(Modifier.weight(1f).fillMaxWidth()) {
            ApercuCamera(previewView, Modifier.fillMaxSize())
            IconButton(
                onClick = { cameraAvant = !cameraAvant },
                modifier = Modifier.align(Alignment.TopEnd).padding(8.dp)
            ) { Icon(Icons.Default.Refresh, "Changer de caméra", tint = MaterialTheme.colorScheme.onPrimary) }
            if (vm.traitement) CircularProgressIndicator(Modifier.align(Alignment.Center))
        }
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(vm.etudiant?.nomComplet ?: "Étudiant", fontWeight = FontWeight.SemiBold)
            if (vm.etudiant?.visageEnregistre == true) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text("Un visage est déjà enregistré.", modifier = Modifier.weight(1f), style = MaterialTheme.typography.bodySmall)
                    OutlinedButton(onClick = vm::supprimerVisage) { Text("Supprimer") }
                }
            }
            Text(
                "Photo $nb / ${ParametresIA.PHOTOS_MAX} — de face, puis légèrement de côté (min. ${ParametresIA.PHOTOS_MIN}).",
                style = MaterialTheme.typography.bodySmall
            )
            if (nb > 0) LazyRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                itemsIndexed(vm.captures) { i, c ->
                    Box {
                        Image(
                            c.recadrage.asImageBitmap(), null,
                            contentScale = ContentScale.Crop,
                            modifier = Modifier.size(56.dp).clip(RoundedCornerShape(8.dp))
                        )
                        Icon(
                            Icons.Default.Close, "Retirer",
                            modifier = Modifier.align(Alignment.TopEnd).size(18.dp).clickable { vm.retirer(i) }
                        )
                    }
                }
            }
            Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.clickable { vm.consentement = !vm.consentement }) {
                Checkbox(vm.consentement, onCheckedChange = { vm.consentement = it })
                Text("L'étudiant a donné son accord pour l'enregistrement de son visage.", style = MaterialTheme.typography.bodySmall)
            }
            MessageErreur(vm.erreur)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedButton(
                    onClick = { prendrePhoto() },
                    enabled = !vm.traitement && nb < ParametresIA.PHOTOS_MAX,
                    modifier = Modifier.weight(1f).height(50.dp)
                ) { Text("Prendre la photo") }
                Button(
                    onClick = vm::enregistrer,
                    enabled = !vm.traitement && nb >= ParametresIA.PHOTOS_MIN,
                    modifier = Modifier.weight(1f).height(50.dp)
                ) { Text("Enregistrer") }
            }
        }
    }
}
