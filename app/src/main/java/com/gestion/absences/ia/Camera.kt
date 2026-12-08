package com.gestion.absences.ia

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Button
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.core.content.ContextCompat
import kotlin.coroutines.resume
import kotlin.coroutines.suspendCoroutine

/** Récupère le fournisseur de caméra CameraX sans bloquer le thread principal. */
suspend fun Context.cameraProvider(): ProcessCameraProvider = suspendCoroutine { cont ->
    val future = ProcessCameraProvider.getInstance(this)
    future.addListener({ cont.resume(future.get()) }, ContextCompat.getMainExecutor(this))
}

/** Gère la permission caméra : affiche [contenu] si accordée, sinon un message et un bouton. */
@Composable
fun AvecPermissionCamera(contenu: @Composable () -> Unit) {
    val context = LocalContext.current
    var accordee by remember {
        mutableStateOf(ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED)
    }
    val demande = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { accordee = it }
    LaunchedEffect(Unit) { if (!accordee) demande.launch(Manifest.permission.CAMERA) }

    if (accordee) contenu()
    else Column(
        Modifier.fillMaxSize().padding(32.dp),
        verticalArrangement = Arrangement.Center,
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text("L'accès à la caméra est nécessaire pour la reconnaissance faciale.", textAlign = TextAlign.Center)
        Button(onClick = { demande.launch(Manifest.permission.CAMERA) }, modifier = Modifier.padding(top = 16.dp)) {
            Text("Autoriser la caméra")
        }
    }
}

/** Aperçu caméra (PreviewView de CameraX) intégré dans Compose. */
@Composable
fun ApercuCamera(previewView: PreviewView, modifier: Modifier = Modifier) {
    AndroidView(factory = { previewView }, modifier = modifier)
}
