# Gestion des absences — Flutter + IA embarquée

Application Android de gestion des absences avec **appel manuel** ou **appel par reconnaissance faciale** à partir d'une vidéo de 10 secondes. L'IA (détection de visage ML Kit, alignement des yeux, MobileFaceNet/TFLite et similarité cosinus) s'exécute **entièrement sur le téléphone**, sans envoyer la vidéo à un serveur.

Trois espaces : **administrateur**, **professeur**, **étudiant**.

> **Configuration Firebase requise.** Ce dépôt ne contient volontairement aucun fichier `google-services.json`, aucune clé de compte de service et aucun mot de passe de production. Vous devez créer votre propre projet Firebase et placer votre `google-services.json` localement (voir § 2).

---

## 1. Fonctionnalités

| Espace | Fonctions |
|---|---|
| **Administrateur** | Comptes (recherche, filtres, création, import CSV), groupes, matières, séances (répétition hebdomadaire), enregistrement des visages, statistiques |
| **Professeur** | Séances du jour, appel manuel ou vidéo, correction du résultat de l'IA, historique, réponses aux réclamations |
| **Étudiant** | Mes absences (total, par matière, détail), réclamation avec justificatif photo, suivi des réponses, alerte au-delà de 5 absences non justifiées |
| **IA embarquée** | Détection des visages (ML Kit), alignement des yeux, empreinte faciale (MobileFaceNet/TFLite), appariement par similarité cosinus — 100 % hors ligne |
| **Notifications** | FCM à la validation d'une absence, à la réponse d'une réclamation et au dépassement du seuil |

### Stack

- Flutter / Dart, Material 3, `provider`
- Firebase Auth, Cloud Firestore, Storage, Cloud Functions, Cloud Messaging
- `google_mlkit_face_detection`, `tflite_flutter`, `image`, `camera`, `image_picker`
- Android 8.0+ (`minSdk 26`), package `com.gestion.absences`

---

## 2. Configuration Firebase (obligatoire)

### 2.1 Créer le projet

1. Créez un projet sur <https://console.firebase.google.com>.
2. Ajoutez une **application Android** avec le package **`com.gestion.absences`**.
3. Téléchargez **`google-services.json`** et placez-le ici :

```text
flutter_app/android/app/google-services.json
```

Ce fichier est ignoré par Git. Ne le commitez jamais.

4. Dans la console Firebase, activez :
   - **Authentication** → méthode **E-mail/Mot de passe** ;
   - **Cloud Firestore** (mode production, région `europe-west1` de préférence) ;
   - **Storage** ;
   - **Cloud Messaging** (automatique pour Android) ;
   - le forfait **Blaze** pour les Cloud Functions (le quota gratuit suffit en général).

### 2.2 Déployer les règles et les fonctions

```bash
cd firebase
firebase login
firebase use --add          # sélectionnez votre projet
cd functions && npm install && cd ..
firebase deploy --only firestore,storage,functions
```

Les fonctions utilisent la région `europe-west1`.

### 2.3 Créer les comptes de test et le premier administrateur

L'application ne permet pas de s'inscrire soi-même. Le script crée un administrateur, deux professeurs, six étudiants, deux groupes, trois matières et des séances de démonstration.

1. Console Firebase → **Paramètres du projet** → **Comptes de service** → *Générer une nouvelle clé privée*.
2. Enregistrez le fichier sous **`firebase/scripts/service-account.json`**.
   Ce fichier est ignoré par Git : ne le partagez jamais.
3. Lancez en choisissant vous-même le mot de passe de test (il n'est pas stocké dans le dépôt) :

```bash
cd firebase/scripts
npm install
MOT_DE_PASSE='un-mot-de-passe-de-test' node creer-donnees-test.js
```

Comptes créés :

| Rôle | Email |
|---|---|
| Administrateur | `admin@ecole.ma` |
| Professeur (Java, Maths) | `prof.java@ecole.ma` |
| Professeur (Réseaux) | `prof.reseaux@ecole.ma` |
| Étudiants GI-2A | `etudiant1@ecole.ma` … `etudiant4@ecole.ma` |
| Étudiants GI-2B | `etudiant5@ecole.ma`, `etudiant6@ecole.ma` |

> Les comptes ci-dessus sont uniquement destinés aux tests. Le mot de passe est celui que vous avez passé dans `MOT_DE_PASSE`.

---

## 3. Lancer l'application

Prérequis : Flutter SDK (Dart 3.9+), Android SDK, un téléphone Android 8.0+ ou un émulateur.

```bash
cd flutter_app
flutter pub get
flutter run
```

Le fichier `google-services.json` doit être présent dans `flutter_app/android/app/`, sinon la compilation Android échoue.

### Construire et installer l'APK par USB

Activez le **débogage USB** sur le téléphone, branchez-le, puis :

```bash
cd flutter_app
./build_install.sh
```

Ou manuellement :

```bash
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell am start -n com.gestion.absences/com.gestion.absences.gestion_absences.MainActivity
```

L'APK est généré dans `flutter_app/build/app/outputs/flutter-apk/app-debug.apk`.

---

## 4. Reconnaissance faciale

### Modèle

Le modèle **`flutter_app/assets/mobilefacenet.tflite`** est inclus pour la démonstration. Sa source, son empreinte SHA-256 et sa licence BSD-3-Clause sont documentées dans **`flutter_app/assets/MODEL_LICENSE.txt`**.

Le modèle est fourni tel quel, pour un usage scolaire/démonstration. Il ne constitue pas une autorisation de déploiement biométrique en production : une reconnaissance faciale réelle exige le consentement des personnes, une base légale, une politique de conservation et une évaluation des erreurs et biais.

### Utilisation

1. **Enregistrer les visages** : Admin → Comptes → compte étudiant → *Enregistrer le visage*. Ajoutez **3 à 5 photos de face**, avec les **deux yeux visibles**, un bon éclairage et le visage occupant au moins **20 % de la largeur**. L'IA aligne les yeux sur un gabarit ArcFace 112 × 112 avant de calculer l'empreinte. Seuls les vecteurs sont stockés dans `users/{id}/prive/visage` ; les photos sont supprimées après l'analyse.
2. **Faire l'appel** : Professeur → Séance → *Appel par vidéo (IA)*. Filmez environ 10 secondes en gardant les visages de face, pas trop petits, avec une lumière uniforme.
3. L'analyse extrait 3 images/seconde, aligne chaque visage détecté et le compare aux empreintes du groupe.
4. Un étudiant est reconnu s'il apparaît dans au moins **3 images**, avec un score cosinus ≥ **0,55** et une marge ≥ **0,05** sur le deuxième étudiant.
5. Le professeur **corrige le résultat avant validation**. Les visages non reconnus sont affichés pour être associés manuellement.

> **Après une mise à jour de l'IA**, les anciennes empreintes (version 1, calculées sans alignement des yeux) sont ignorées. Le compte affiche **« visage à ré-enregistrer »** : ré-enregistrez le visage, sinon l'IA le marquera absent (vous pourrez toujours corriger manuellement).

### Pourquoi un étudiant présent peut être marqué absent

- **Empreinte ancienne ou visage non enregistré** : l'étudiant ne peut pas être reconnu. Vérifiez Admin → Comptes (`visage à ré-enregistrer` / pas de visage).
- **Visage trop petit / trop loin**, flou, de profil, masqué, en contre-jour ou mal éclairé.
- **Photos d'enregistrement de mauvaise qualité** : visage de profil, yeux cachés, photo sombre ou visage trop petit.
- **Seuil ou marge trop stricts** : `seuilSimilarite` vaut `0,55` et `margeSimilarite` vaut `0,05` dans `flutter_app/lib/ia/parametres_ia.dart`. Ne les baissez qu'après avoir vérifié les scores réels dans les logs.
- **Vidéo trop courte** ou visage visible dans moins de 3 images.
- **Groupe de la séance** ne correspond pas au groupe des étudiants.

L'IA est une aide à l'appel : le résultat doit toujours être vérifié par le professeur avant validation.

### Diagnostic des scores

En build debug, l'application écrit une ligne `[IA]` par image analysée avec le nombre de visages, le meilleur étudiant, son score et si le match est retenu :

```bash
adb logcat | grep '\[IA\]'
```

Exemple : `[IA] frame 12: 4 visage(s) 3f2a91c8=0.78✓, ...`. Si un étudiant présent a un score autour de 0,3–0,4, son empreinte est probablement ancienne ou de mauvaise qualité : ré-enregistrez son visage.

---

## 5. Architecture du dépôt

```text
.
├── flutter_app/                 # application Flutter (avec IA)
│   ├── lib/
│   │   ├── data/                # repositories Firebase + état de session
│   │   ├── ia/                  # ML Kit, alignement des yeux, TFLite, matching cosinus, analyse vidéo
│   │   ├── models/              # modèles Firestore + ResultatAppel
│   │   ├── services/            # notifications FCM
│   │   └── ui/                  # écrans Auth / Admin / Prof / Étudiant
│   ├── assets/                  # modèle TFLite + licence
│   ├── android/
│   └── third_party/             # correctifs locaux camera_android_camerax / video_thumbnail
└── firebase/
    ├── firestore.rules
    ├── firestore.indexes.json
    ├── storage.rules
    ├── functions/               # notifications + suppression de comptes
    └── scripts/                 # création des comptes de test
```

---

## 6. Sécurité et données

- Les règles Firestore et Storage sont dans `firebase/`. Déployez-les avant d'utiliser l'application.
- Les embeddings faciaux sont stockés dans une sous-collection privée (`users/{id}/prive/visage`) et ne sont pas lisibles par les étudiants.
- Ne commitez jamais :
  - `google-services.json`
  - `firebase/scripts/service-account.json`
  - un keystore ou `key.properties`
  - des captures d'écran ou données personnelles réelles
- La vidéo d'appel n'est pas envoyée à Firebase ; elle est analysée localement puis supprimée du cache de l'application.

---

## 7. Dépannage

| Problème | Solution |
|---|---|
| `File google-services.json is missing` | Placez votre fichier dans `flutter_app/android/app/`. |
| `The query requires an index` | Déployez les index : `firebase deploy --only firestore`. |
| Aucun visage reconnu | Vérifiez que les visages sont marqués « visage OK » (pas « à ré-enregistrer »), l'éclairage, la distance et les scores dans `adb logcat | grep '\[IA\]'`. |
| « visage à ré-enregistrer » | L'empreinte date de l'ancienne version sans alignement. Ré-enregistrez le visage avec 3 à 5 photos de face, yeux visibles. |
| Scores faibles (< 0,4) | Visage trop petit/flou, photo d'enregistrement de mauvaise qualité ou empreinte ancienne. Rapprochez-vous, améliorez la lumière et ré-enregistrez. |
| Les notifications ne partent pas | Vérifiez le forfait Blaze, le déploiement des fonctions et l'autorisation notifications Android. |
| `flutter pub get` échoue | Vérifiez la version de Flutter/Dart et la connexion réseau. |

---

## Licence du modèle

Voir `flutter_app/assets/MODEL_LICENSE.txt`. Le code applicatif n'est pas publié sous une licence explicite dans ce dépôt.
