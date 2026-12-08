# Gestion des absences — application Android

Application Android (Kotlin, Jetpack Compose, MVVM) qui remplace la feuille d'appel papier.
L'appel se fait à la main ou par reconnaissance faciale à partir d'une vidéo de 10 secondes.
Firebase gère les comptes et les données, et les étudiants reçoivent une notification quand ils sont absents.

Trois espaces : **administrateur**, **professeur**, **étudiant**. Chaque compte n'accède qu'à son espace.

---

## 1. Installation (à faire une fois)

### 1.1 Prérequis
- Android Studio (version Ladybug ou plus récente), avec le JDK 17 fourni.
- Un téléphone Android 8.0+ (API 26). La caméra est nécessaire pour l'IA : l'émulateur suffit pour le reste.
- Un compte Google pour Firebase.
- Node.js 20 et Firebase CLI (`npm install -g firebase-tools`) pour déployer les règles et les fonctions.

### 1.2 Créer le projet Firebase
1. Sur https://console.firebase.google.com, créez un projet.
2. Ajoutez une **application Android** avec le nom de package `com.gestion.absences`.
3. Téléchargez **`google-services.json`** et placez-le dans **`app/`** (à côté de `app/build.gradle.kts`).
   Sans ce fichier, le projet ne compile pas.
4. Dans la console, activez :
   - **Authentication** > méthode **E-mail/Mot de passe** ;
   - **Firestore Database** (mode production, région `eur3` ou `europe-west1`) ;
   - **Storage** ;
   - le forfait **Blaze** (obligatoire pour les Cloud Functions ; le quota gratuit suffit pour le projet).

### 1.3 Déployer les règles de sécurité et les Cloud Functions
```bash
cd firebase
firebase login
firebase use --add            # choisir votre projet
cd functions && npm install && cd ..
firebase deploy --only firestore,storage,functions
```

### 1.4 Créer les comptes de test (et le premier administrateur)
L'application ne permet pas de créer son propre compte. Le premier administrateur se crée avec ce script :
1. Console Firebase > Paramètres du projet > **Comptes de service** > *Générer une nouvelle clé privée*.
   Enregistrez le fichier sous `firebase/scripts/service-account.json`.
   **Ne le partagez jamais et ne le mettez pas sur GitHub** (il est dans `.gitignore`).
2. Lancez :
```bash
cd firebase/scripts
npm install
node creer-donnees-test.js
```
Le script crée ces comptes. Mot de passe pour tous : **`Test1234`**.

| Rôle | Email |
|---|---|
| Administrateur | admin@ecole.ma |
| Professeur (Java, Maths) | prof.java@ecole.ma |
| Professeur (Réseaux) | prof.reseaux@ecole.ma |
| Étudiants GI-2A | etudiant1@ecole.ma … etudiant4@ecole.ma |
| Étudiants GI-2B | etudiant5@ecole.ma, etudiant6@ecole.ma |

Il crée aussi 2 groupes, 3 matières et des séances pour hier, aujourd'hui et demain.

### 1.5 Ajouter le modèle de reconnaissance faciale
Le modèle n'est pas fourni dans le zip. Il faut un fichier **MobileFaceNet au format TensorFlow Lite** :
1. Cherchez « MobileFaceNet tflite » sur GitHub. Plusieurs projets Android de reconnaissance faciale fournissent un fichier `MobileFaceNet.tflite` prêt à l'emploi. **Vérifiez la licence du projet** avant de l'utiliser.
2. Renommez-le **`mobilefacenet.tflite`** et placez-le dans **`app/src/main/assets/`** (créez le dossier `assets`).

Le code lit lui-même la taille d'entrée du modèle (112×112), sa dimension de sortie (128 ou 192) et sa taille de lot (1 ou 2).
La plupart des variantes de MobileFaceNet fonctionnent donc sans modification.
Si le modèle est absent, l'application fonctionne quand même. Seuls l'enregistrement des visages et l'appel vidéo affichent un message d'erreur.

### 1.6 Lancer
Ouvrez le dossier dans Android Studio, attendez la synchronisation Gradle, puis lancez l'application (▶).
Pour générer l'APK : *Build > Build App Bundle(s) / APK(s) > Build APK(s)*.

---

## 2. Architecture

```
UI (Jetpack Compose)  →  ViewModel  →  Repository  →  Firebase (Auth, Firestore, Storage)
                                    ↘
                     Module IA (sur le téléphone, hors ligne) : CameraX → ML Kit → TFLite → cosinus
```

```
app/src/main/java/com/gestion/absences/
├── AbsencesApp.kt, MainActivity.kt, ServiceLocator.kt   ← démarrage, injection des dépendances
├── data/
│   ├── model/Models.kt           ← les 6 collections Firestore
│   ├── model/ResultatAppel.kt    ← CONTRAT entre le module IA et l'écran d'appel
│   └── repository/               ← accès Firebase (un Repository par domaine)
├── ia/                           ← module de reconnaissance faciale (Perso 4)
│   ├── ParametresIA.kt           ← seuils à régler en test
│   ├── FaceDetectorHelper.kt     ← ML Kit (détection + recadrage)
│   ├── FaceEmbedder.kt           ← MobileFaceNet / TFLite (embeddings)
│   ├── FaceMatcher.kt            ← similarité cosinus + association visages ↔ étudiants
│   ├── VideoFrameExtractor.kt    ← extraction des images de la vidéo
│   └── FaceRecognitionEngine.kt  ← enchaîne tout, produit le ResultatAppel
├── notifications/                ← réception des notifications push
└── ui/
    ├── auth/      ← connexion, mot de passe (C-01 à C-03)
    ├── admin/     ← comptes, groupes, matières, séances, stats, visages (A-01 à A-06)
    ├── prof/      ← séances, appel, vidéo, historique, réclamations (P-01 à P-06)
    ├── etudiant/  ← absences, réclamations (E-01 à E-05)
    ├── navigation/, common/, theme/
firebase/
├── firestore.rules, storage.rules   ← sécurité par rôle
├── functions/index.js               ← notifications (E-02, E-04, E-05), suppression de comptes
└── scripts/creer-donnees-test.js    ← comptes de test
```

### Correspondance avec le cahier des charges

| ID | Où |
|---|---|
| C-01, C-02 | `ui/auth/AuthScreens.kt` (connexion), `ui/navigation/AppNavigation.kt` (redirection par rôle) |
| C-03 | menu ⋮ en haut à droite : *Changer le mot de passe*, *Se déconnecter* |
| A-01, A-02 | Admin > onglet **Comptes** (recherche, filtres par rôle et par groupe), `CompteEditScreen.kt` |
| A-03, A-04 | Admin > onglets **Groupes** et **Matières** (choix du prof et des groupes) |
| A-05 | Admin > Comptes > icône visage → `EnregistrementVisageScreen.kt` |
| A-06 | Admin > onglet **Stats** |
| (séances) | Admin > onglet **Séances** (avec répétition hebdomadaire) |
| P-01 | Prof > onglet **Séances** (aujourd'hui / à venir / passées) |
| P-02, P-04 | `AppelScreen.kt` : interrupteur présent/absent, correction du résultat IA, validation |
| P-03 | `VideoAppelScreen.kt` + package `ia/` |
| P-05 | Prof > onglet **Historique** (filtre par groupe et par étudiant) |
| P-06 | Prof > onglet **Réclamations** (accepter/refuser + commentaire) |
| E-01 | Étudiant > **Mes absences** (total, par matière, détail) |
| E-02 | Cloud Function `notifierAbsence` + `AbsencesMessagingService` |
| E-03 | `NouvelleReclamationScreen` (photo → Firebase Storage) |
| E-04 | Étudiant > **Réclamations** + notification de réponse |
| E-05 | Bandeau d'alerte dans l'app + notification (seuil : 5 absences non justifiées) |

### Choix techniques à connaître
- **Création de comptes par l'admin.** On passe par une seconde instance `FirebaseApp`, pour que l'administrateur ne soit pas déconnecté (`AuthRepository.creerCompteAuth`).
- **Suppression de comptes.** L'application supprime le profil Firestore. La Cloud Function `supprimerCompte` supprime ensuite le compte de connexion et les données de visage, ce qu'un téléphone n'a pas le droit de faire.
- **Embeddings.** Ils sont stockés dans `users/{id}/prive/visage` et non dans le document `users`. Les règles Firestore peuvent ainsi les cacher aux étudiants. Seuls les vecteurs sont stockés, jamais les photos.
- **Champs dénormalisés.** Certains champs sont recopiés (par ex. `matiereNom` et `profId` dans une absence), parce que Firestore ne fait pas de jointures. Ils permettent aussi d'écrire des règles de sécurité simples.
- **Hors ligne.** Le cache Firestore est persistant. Un appel validé sans réseau est gardé sur le téléphone, puis envoyé automatiquement. La reconnaissance faciale n'a jamais besoin du réseau.
- **Pas de doublons.** L'identifiant d'une absence vaut `seanceId_etudiantId`. Refaire l'appel corrige donc l'appel précédent au lieu de créer des doublons.

---

## 3. Le module IA

### Phase 1 : enregistrement (administrateur)
Le cahier des charges demande 3 à 5 photos. Pour chacune, ML Kit vérifie qu'il y a **un seul** visage et le recadre.
MobileFaceNet calcule ensuite 2 vecteurs : celui du visage et celui de son image miroir.
Les vecteurs sont enregistrés dans Firestore avec l'accord de l'étudiant (case à cocher obligatoire).

### Phase 2 : appel par vidéo (professeur)
1. Le professeur filme 10 s (CameraX, caméra arrière, sans son).
2. L'application extrait 3 images par seconde, soit environ 30 images.
3. ML Kit détecte les visages de chaque image, et MobileFaceNet les transforme en vecteurs.
4. Chaque visage est comparé **uniquement aux étudiants du groupe de la séance**, par similarité cosinus.
   Dans une même image, un étudiant ne peut correspondre qu'à un seul visage.
5. Un étudiant est **présent** s'il est reconnu dans au moins 2 images.
6. Les visages vus dans plusieurs images mais non reconnus sont regroupés par personne et montrés au professeur.
   Il peut les associer à un étudiant, avec une suggestion du plus proche.
7. **La vidéo est supprimée** dès la fin de l'analyse. Rien n'est enregistré avant que le professeur valide.

### Le contrat entre l'IA et l'écran d'appel (Perso 2 ↔ Perso 4)
Voir `data/model/ResultatAppel.kt`. L'IA produit un `ResultatAppel`
(présents avec le nombre d'images et le score, absents, visages inconnus).
L'écran d'appel le lit dans `ServiceLocator.resultatAppelEnAttente`.
L'appel manuel utilise le même écran.

### Régler l'IA (à faire en classe, pendant les tests)
Tous les réglages sont dans `ia/ParametresIA.kt` :

| Paramètre | Défaut | Si… | Alors |
|---|---|---|---|
| `SEUIL_SIMILARITE` | 0.60 | des étudiants absents sont marqués présents (faux positifs) | **monter** (0.65, 0.70) |
| | | trop d'étudiants présents ne sont pas reconnus | **baisser** (0.55, 0.50) |
| `IMAGES_MIN_PRESENCE` | 2 | faux positifs isolés | monter à 3 |
| `IMAGES_PAR_SECONDE` | 3 | analyse trop lente | baisser à 2 |
| | | étudiants du fond ratés | monter à 4 ou 5 |
| `TAILLE_MIN_VISAGE` | 0.04 | les visages du fond sont ignorés | baisser à 0.03 |

**Méthode conseillée.** Faites une dizaine d'appels vidéo en classe et comparez avec un appel manuel.
Pour chaque seuil, notez les faux positifs et les non-reconnus, puis gardez le meilleur compromis.
Le champ `mode` (MANUEL / IA) de chaque absence et l'écran Stats permettent ensuite de mesurer la fiabilité.
Les tests unitaires de la comparaison se lancent avec `./gradlew test` (`FaceMatcherTest`).

---

## 4. Répartition dans l'équipe

| Personne | Fichiers principaux |
|---|---|
| Perso 1 — Fondations + Admin | `data/`, `ServiceLocator`, `ui/auth`, `ui/navigation`, `ui/admin` (sauf visage), `firebase/firestore.rules`, `firebase/scripts` |
| Perso 2 — Professeur | `ui/prof/ProfHomeScreen.kt`, `ui/prof/AppelScreen.kt`, `AbsenceRepository`, `ReclamationRepository.repondre` |
| Perso 3 — Étudiant + notifications | `ui/etudiant`, `notifications/`, `firebase/functions`, `firebase/storage.rules` |
| Perso 4 — IA | `ia/`, `ui/prof/VideoAppelScreen.kt`, `ui/admin/EnregistrementVisageScreen.kt`, `FaceRepository` |

---

## 5. Problèmes fréquents

| Problème | Solution |
|---|---|
| `File google-services.json is missing` | Placer le fichier dans `app/` (étape 1.2). |
| Connexion : « Ce compte n'a pas de profil » | Le compte existe dans Authentication mais pas dans la collection `users`. Créez-le depuis l'app admin ou avec le script. |
| « Action non autorisée pour votre rôle » | Les règles Firestore ne sont pas déployées, ou le champ `role` du profil est faux. |
| Pas de notification | Vérifier que les fonctions sont déployées (`firebase functions:log`), que la permission de notification est accordée, et que le champ `jetonFCM` est rempli dans le profil. |
| « Modèle mobilefacenet.tflite introuvable » | Étape 1.5. |
| Tout le monde « non reconnu » | Visages non enregistrés pour ce groupe, ou seuil trop haut. Voir *Régler l'IA*. |
| Erreur Gradle de version | *File > Settings > Build Tools > Gradle* : utiliser le JDK 17 ; laisser Android Studio proposer les mises à jour du plugin si besoin. |
